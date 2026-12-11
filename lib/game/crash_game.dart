import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;

import '../services/save_service.dart';
import 'art/art_atlas.dart';
import 'components/ground.dart';
import 'components/obstacle.dart';
import 'components/offscreen_indicator.dart';
import 'components/pickup.dart';
import 'components/player_car.dart';
import 'components/skid_marks.dart';
import 'config/tuning.dart';
import 'effects/explosion.dart';
import 'effects/tyre_smoke.dart';
import 'systems/audio_system.dart';
import 'systems/camera_rig.dart';
import 'systems/crash_rules.dart';
import 'systems/haptics.dart';
import 'systems/nitro_system.dart';
import 'systems/obstacle_field.dart';
import 'systems/pickup_spawner.dart';
import 'systems/score_system.dart';
import 'systems/spawner.dart';

enum GameState { menu, playing, paused, wrecked, gameOver }

enum PopupKind { crash, drift, pickup }

/// A short message for the HUD popup (combo, drift bonus, pickup).
@immutable
class HudPopup {
  const HudPopup(this.text, this.kind);
  final String text;
  final PopupKind kind;
}

/// Root game. Owns the world, camera and game state; Flutter overlays read
/// state from here.
class CrashGame extends FlameGame with HasCollisionDetection {
  /// [preloadedAtlas] lets tests load the art outside the fake clock.
  CrashGame({required this.save, this.preloadedAtlas});

  final ArtAtlas? preloadedAtlas;

  static const overlayMainMenu = 'main_menu';
  static const overlayHud = 'hud';
  static const overlayDriftButton = 'drift_button';
  static const overlayNitroButton = 'nitro_button';
  static const overlayPauseMenu = 'pause_menu';
  static const overlayDebug = 'debug';
  static const overlayDebugToggle = 'debug_toggle';
  static const overlayGameOver = 'game_over';
  static const overlayGarage = 'garage';

  static const _playOverlays = [
    overlayHud,
    overlayDriftButton,
    overlayNitroButton,
  ];

  final SaveService save;

  late final ArtAtlas atlas;
  late final Ground ground;
  late final PlayerCar player;
  late final CameraRig cameraRig;
  late final JoystickComponent joystick;
  late final CrashRules rules = CrashRules(this);
  final ScoreSystem score = ScoreSystem()..running = false;
  final Spawner spawner = Spawner();
  final PickupSpawner pickups = PickupSpawner();
  final ObstacleField obstacles = ObstacleField();
  final NitroSystem nitro = NitroSystem();
  final SkidMarks skidMarks = SkidMarks();
  final TyreSmoke smoke = TyreSmoke();
  final Explosions explosions = Explosions();
  final AudioSystem audio = AudioSystem();
  final Haptics haptics = Haptics();
  final FpsComponent fps = FpsComponent(windowSize: Tuning.fpsWindowFrames);

  /// Latest HUD message; the HUD listens and animates it.
  final ValueNotifier<HudPopup?> popup = ValueNotifier(null);

  /// Held by the drift button overlay.
  bool driftHeld = false;

  GameState state = GameState.menu;
  bool get isPlaying => state == GameState.playing;

  /// True if the last finished run set a new best score.
  bool lastRunWasBest = false;

  double _gameOverTimer = 0;

  /// Game speed: 1 = normal. Drops for the death cam and eases back.
  double timeScale = 1;

  @override
  Color backgroundColor() => arena.groundColor;

  ArenaSpec get arena => Tuning.arena(save.selectedArena);
  CarSpec get car => Tuning.carById(save.selectedCar);

  @override
  Future<void> onLoad() async {
    atlas =
        preloadedAtlas ??
        await ArtAtlas.load(
          images,
          PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 2,
        );
    haptics.enabled = save.vibration;
    addAll([fps, score, audio, nitro, haptics]);

    ground = Ground(camera, atlas);

    player = PlayerCar();
    cameraRig = CameraRig(player: player, camera: camera);
    world.addAll([
      ground,
      skidMarks,
      obstacles,
      player,
      // Added after the player so it reads this frame's position.
      cameraRig,
      spawner,
      pickups,
      smoke,
      explosions,
    ]);

    joystick = JoystickComponent(
      knob: CircleComponent(
        radius: Tuning.joystickKnobRadius,
        paint: Paint()..color = Palette.joystickKnob,
      ),
      background: CircleComponent(
        radius: Tuning.joystickSize / 2,
        paint: Paint()..color = Palette.joystickBase,
      ),
      margin: const EdgeInsets.only(
        left: Tuning.joystickMarginLeft,
        bottom: Tuning.joystickMarginBottom,
      ),
    );
    camera.viewport.add(OffscreenIndicators());

    overlays.addAll([overlayMainMenu, overlayDebugToggle]);
    if (Tuning.debugOverlayOnAtStart) overlays.add(overlayDebug);
    audio.setLoopsSilenced(true);
    _applyArena();
  }

  // ------------------------------------------------------------ garage / arena

  void _applyArena() {
    final a = arena;
    ground.setArena(a.id);
    skidMarks.setColor(a.skidColor);
    smoke.setColor(a.smokeColor);
    player.physics.surfaceGrip = a.gripScale;
  }

  /// Menu: pick an arena (applied at once so the menu background changes).
  void selectArena(ArenaId id) {
    save.selectArena(id);
    _applyArena();
    obstacles.reset();
  }

  /// Garage: equip an owned car.
  void selectCar(String id) {
    save.selectCar(id);
    player.setCar(car);
  }

  /// Garage: buy a car. Returns true on success.
  bool buyCar(CarSpec spec) => save.buyCar(spec);

  void openGarage() {
    overlays
      ..remove(overlayMainMenu)
      ..add(overlayGarage);
  }

  void closeGarage() {
    overlays
      ..remove(overlayGarage)
      ..add(overlayMainMenu);
  }

  @override
  void update(double dt) {
    // Camera never rotates, so screen direction == world direction.
    if (isPlaying) {
      player.input.setFrom(joystick.relativeDelta);
      player.handbrake = driftHeld;
    } else {
      player.input.setZero();
      player.handbrake = false;
    }
    // Death-cam slow motion recovers in real time.
    if (timeScale < 1) {
      timeScale = min(
        1,
        timeScale + (1 - Tuning.deathSlowMo) / Tuning.deathSlowMoRecover * dt,
      );
    }
    super.update(dt * timeScale);

    if (isPlaying) {
      final ph = player.physics;
      final banked = score.trackDrift(
        dt,
        slipping: ph.slipAmount > Tuning.skidSlipThreshold,
        speedRatio: ph.speed / ph.tuning.maxSpeed,
      );
      if (banked > 0) showPopup('Drift! +$banked', PopupKind.drift);
    }

    if (state == GameState.wrecked) {
      _gameOverTimer -= dt;
      if (_gameOverTimer <= 0) _showGameOver();
    }
  }

  // ------------------------------------------------------------ run flow

  void _resetRun() {
    spawner.reset();
    pickups.reset();
    obstacles.reset();
    score.reset();
    player.reset();
    nitro.reset();
    skidMarks.clear();
    smoke.clear();
    explosions.clear();
    cameraRig.snapToPlayer();
    popup.value = null;
    driftHeld = false;
    _gameOverTimer = 0;
    timeScale = 1;
  }

  void startRun() {
    _resetRun();
    _applyArena();
    player.setCar(car);
    state = GameState.playing;
    spawner.enabled = true;
    pickups.enabled = true;
    score.running = true;
    if (joystick.parent == null) camera.viewport.add(joystick);
    overlays
      ..removeAll([overlayMainMenu, overlayGameOver, overlayPauseMenu])
      ..addAll(_playOverlays);
    audio
      ..setLoopsSilenced(false)
      ..setMusicMode(MusicMode.run);
    resumeEngine();
  }

  void pause() {
    if (!isPlaying) return;
    state = GameState.paused;
    driftHeld = false;
    overlays.add(overlayPauseMenu);
    audio
      ..setLoopsSilenced(true)
      ..setMusicMode(MusicMode.paused);
    pauseEngine();
  }

  void resume() {
    if (state != GameState.paused) return;
    state = GameState.playing;
    overlays.remove(overlayPauseMenu);
    audio
      ..setLoopsSilenced(false)
      ..setMusicMode(MusicMode.run);
    resumeEngine();
  }

  void goToMenu() {
    _resetRun();
    state = GameState.menu;
    spawner.enabled = false;
    pickups.enabled = false;
    score.running = false;
    joystick.removeFromParent();
    overlays
      ..removeAll([..._playOverlays, overlayGameOver, overlayPauseMenu])
      ..add(overlayMainMenu);
    audio
      ..setLoopsSilenced(true)
      ..setMusicMode(MusicMode.menu);
    resumeEngine();
  }

  void wreckPlayer() {
    if (state != GameState.playing) return;
    state = GameState.wrecked;
    score.running = false;
    spawner.enabled = false;
    pickups.enabled = false;
    driftHeld = false;
    explosions.explode(
      player.position.x,
      player.position.y,
      scale: Tuning.bigExplosionScale,
    );
    cameraRig
      ..shake(Tuning.shakeOnPlayerWrecked)
      ..focusOnWreck();
    timeScale = Tuning.deathSlowMo;
    haptics.heavy();
    audio
      ..playExplosion()
      ..setLoopsSilenced(true)
      ..setMusicMode(MusicMode.menu);
    overlays.removeAll([overlayDriftButton, overlayNitroButton]);
    _gameOverTimer = Tuning.gameOverDelay;
  }

  void _showGameOver() {
    state = GameState.gameOver;
    lastRunWasBest = save.recordRun(
      score: score.score,
      time: score.elapsed,
      coins: score.coins,
    );
    overlays
      ..remove(overlayHud)
      ..add(overlayGameOver);
    pauseEngine();
  }

  // ------------------------------------------------------------ events

  /// One crash worth coins (enemy-enemy, enemy-obstacle, bomb blast).
  void rewardCrash() {
    if (!isPlaying) return;
    final earned = score.registerCrash();
    if (score.combo >= 2) {
      cameraRig.punch(Tuning.comboZoomPunch * (score.combo - 1));
    }
    showPopup('${_comboName(score.combo)}  +$earned', PopupKind.crash);
    audio.playCoin();
  }

  static String _comboName(int combo) => switch (combo) {
    1 => 'Crash!',
    2 => 'Double Crash! ×2',
    3 => 'Triple Crash! ×3',
    4 => 'Quad Crash! ×4',
    _ => 'Mega Crash! ×$combo',
  };

  void onPlayerHitObstacle(Obstacle o) => rules.playerHitsObstacle(o);

  void onPickup(Pickup p) {
    if (!isPlaying) return;
    p.collect();
    switch (p.kind) {
      case PickupKind.coin:
        score.addCoins(Tuning.coinPickupValue);
        audio.playCoin();
        return;
      case PickupKind.shield:
        player.hasShield = true;
        showPopup('Shield!', PopupKind.pickup);
      case PickupKind.repair:
        player.repair();
        showPopup('+1 HP', PopupKind.pickup);
      case PickupKind.nitro:
        nitro.fill();
        showPopup('Nitro full!', PopupKind.pickup);
      case PickupKind.magnet:
        player.giveMagnet();
        showPopup('Magnet!', PopupKind.pickup);
    }
    audio.playPowerup();
  }

  void onNitroFired() {
    audio.playNitro();
    cameraRig.shake(Tuning.shakeOnNitro);
  }

  void showPopup(String text, PopupKind kind) =>
      popup.value = HudPopup(text, kind);

  // ------------------------------------------------------------ platform

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    switch (state) {
      case AppLifecycleState.resumed:
        audio.setMusicMode(switch (this.state) {
          GameState.playing => MusicMode.run,
          GameState.paused => MusicMode.paused,
          _ => MusicMode.menu,
        });
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        // Come back to the pause menu instead of straight into traffic.
        if (isPlaying) pause();
        audio
          ..setLoopsSilenced(true)
          ..setMusicMode(MusicMode.off);
    }
  }

  void setVibration(bool on) {
    save.setVibration(on);
    haptics.enabled = on;
    if (on) haptics.light();
  }

  void toggleDebug() {
    if (overlays.isActive(overlayDebug)) {
      overlays.remove(overlayDebug);
    } else {
      overlays.add(overlayDebug);
    }
  }

  @override
  void onRemove() {
    popup.dispose();
    super.onRemove();
  }
}
