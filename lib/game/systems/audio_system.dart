import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../config/tuning.dart';
import '../crash_game.dart';

/// Where the music is: menu (calm base layer), run (mixed by intensity),
/// paused (very quiet) or off (app in background).
enum MusicMode { menu, run, paused, off }

/// Engine and tyre-screech loops driven by the player's car, one-shots, and
/// layered music whose drums and lead fade in as the run gets intense.
///
/// If audio fails to start (e.g. in tests), everything here becomes a no-op
/// so the game still runs.
class AudioSystem extends Component with HasGameReference<CrashGame> {
  static const _dir = 'assets/audio';

  SoLoud get _sl => SoLoud.instance;
  bool _ready = false;

  AudioSource? _engine, _screech, _hit, _crash, _explosion, _coin;
  AudioSource? _siren, _powerup, _nitro, _shield;
  SoundHandle? _engineH, _screechH;
  AudioSource? _musicBase, _musicDrums, _musicLead;
  SoundHandle? _baseH, _drumsH, _leadH;

  MusicMode _musicMode = MusicMode.menu;
  double _mDrums = 0, _mLead = 0;

  /// 0..1, how hectic the run is right now (also handy for debugging).
  double intensity = 0;

  double _enginePitch = Tuning.enginePitchIdle;
  double _engineVol = Tuning.engineVolumeIdle;
  double _screechVol = 0;

  /// True while loops should be silent (menu, pause, game over, background).
  /// Starts silent; the game un-silences when a run starts.
  bool _silenced = true;

  @override
  Future<void> onLoad() async {
    try {
      if (!_sl.isInitialized) await _sl.init();
      _engine = await _sl.loadAsset('$_dir/engine_loop.wav');
      _screech = await _sl.loadAsset('$_dir/screech_loop.wav');
      _hit = await _sl.loadAsset('$_dir/hit.wav');
      _crash = await _sl.loadAsset('$_dir/crash.wav');
      _explosion = await _sl.loadAsset('$_dir/explosion.wav');
      _coin = await _sl.loadAsset('$_dir/coin.wav');
      _siren = await _sl.loadAsset('$_dir/siren.wav');
      _powerup = await _sl.loadAsset('$_dir/powerup.wav');
      _nitro = await _sl.loadAsset('$_dir/nitro.wav');
      _shield = await _sl.loadAsset('$_dir/shield.wav');
      _musicBase = await _sl.loadAsset('$_dir/music_base.wav');
      _musicDrums = await _sl.loadAsset('$_dir/music_drums.wav');
      _musicLead = await _sl.loadAsset('$_dir/music_lead.wav');
      // Started together so the layers stay in sync; mixed by volume only.
      _baseH = _sl.play(_musicBase!, volume: 0, looping: true);
      _drumsH = _sl.play(_musicDrums!, volume: 0, looping: true);
      _leadH = _sl.play(_musicLead!, volume: 0, looping: true);
      _engineH = _sl.play(
        _engine!,
        volume: _silenced ? 0 : _engineVol,
        looping: true,
      );
      _screechH = _sl.play(_screech!, volume: 0, looping: true);
      _sl.setRelativePlaySpeed(_engineH!, _enginePitch);
      _ready = true;
      final mode = _musicMode;
      _musicMode = MusicMode.off;
      setMusicMode(mode);
    } on Object catch (e) {
      debugPrint('AudioSystem disabled: $e');
      _ready = false;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_ready) return;
    if (_musicMode == MusicMode.run) _mixRunMusic(dt);
    if (_silenced) return;
    final p = game.player;
    final frames = dt * 60;

    // Engine: pitch and volume from speed, plus a little from throttle input.
    final speedRatio = (p.physics.speed / p.physics.tuning.maxSpeed).clamp(
      0.0,
      1.0,
    );
    final throttle = p.isDestroyed ? 0.0 : p.input.length.clamp(0.0, 1.0);
    final targetPitch =
        Tuning.enginePitchIdle +
        (Tuning.enginePitchMax - Tuning.enginePitchIdle) * speedRatio +
        Tuning.engineThrottlePitch * throttle;
    final targetVol = p.isDestroyed
        ? 0.0
        : Tuning.engineVolumeIdle +
              (Tuning.engineVolumeMax - Tuning.engineVolumeIdle) * speedRatio;
    final ke = 1 - pow(1 - Tuning.engineSmoothing, frames).toDouble();
    _enginePitch += (targetPitch - _enginePitch) * ke;
    _engineVol += (targetVol - _engineVol) * ke;

    // Screech: volume follows slip, eased so it never pops on or off.
    final slip = p.isDestroyed ? 0.0 : p.physics.slipAmount;
    final over =
        ((slip - Tuning.screechSlipThreshold) /
                (1 - Tuning.screechSlipThreshold))
            .clamp(0.0, 1.0);
    final ks = 1 - pow(1 - Tuning.screechSmoothing, frames).toDouble();
    _screechVol += (over * Tuning.screechMaxVolume - _screechVol) * ks;

    _sl
      ..setRelativePlaySpeed(_engineH!, _enginePitch)
      ..setVolume(_engineH!, _engineVol)
      ..setVolume(_screechH!, _screechVol);
  }

  /// Fades both loops out (game over, app paused) or back in.
  void setLoopsSilenced(bool silenced) {
    if (_silenced == silenced) return;
    _silenced = silenced;
    if (!_ready) return; // applied when the loops start
    const fade = Duration(milliseconds: Tuning.loopFadeMs);
    if (silenced) {
      _sl
        ..fadeVolume(_engineH!, 0, fade)
        ..fadeVolume(_screechH!, 0, fade);
    } else {
      _engineVol = Tuning.engineVolumeIdle;
      _screechVol = 0;
      _sl
        ..fadeVolume(_engineH!, _engineVol, fade)
        ..setVolume(_screechH!, 0);
    }
  }

  void playHit() => _oneShot(_hit, Tuning.sfxHitVolume);
  void playCrash() => _oneShot(_crash, Tuning.sfxCrashVolume);
  void playExplosion() => _oneShot(_explosion, Tuning.sfxExplosionVolume);
  void playCoin() => _oneShot(_coin, Tuning.sfxCoinVolume);
  void playSiren() => _oneShot(_siren, Tuning.sfxSirenVolume);
  void playPowerup() => _oneShot(_powerup, Tuning.sfxPowerupVolume);
  void playNitro() => _oneShot(_nitro, Tuning.sfxNitroVolume);
  void playShield() => _oneShot(_shield, Tuning.sfxShieldVolume);

  void _oneShot(AudioSource? source, double volume) {
    if (!_ready || source == null) return;
    _sl.play(source, volume: volume);
  }

  // ------------------------------------------------------------ music

  /// Switches the music mood. Menu/paused/off fade straight to fixed levels
  /// (the engine may be paused, so update() can't do it); run mode is then
  /// mixed every frame by [_mixRunMusic].
  void setMusicMode(MusicMode mode) {
    if (_musicMode == mode) return;
    _musicMode = mode;
    if (!_ready) return; // applied when audio finishes loading
    switch (mode) {
      case MusicMode.menu:
        _fadeMusic(Tuning.musicMenuVolume, 0, 0);
      case MusicMode.paused:
        _fadeMusic(Tuning.musicPausedVolume, 0, 0);
      case MusicMode.off:
        _fadeMusic(0, 0, 0);
      case MusicMode.run:
        _fadeMusic(Tuning.musicBaseVolume, _mDrums, _mLead);
    }
  }

  void _fadeMusic(double base, double drums, double lead) {
    _mDrums = drums;
    _mLead = lead;
    const fade = Duration(milliseconds: Tuning.musicFadeMs);
    _sl
      ..fadeVolume(_baseH!, base, fade)
      ..fadeVolume(_drumsH!, drums, fade)
      ..fadeVolume(_leadH!, lead, fade);
  }

  void _mixRunMusic(double dt) {
    intensity = runIntensity(
      enemies: game.spawner.active.length,
      cap: game.spawner.currentCap,
      combo: game.score.combo,
      elapsed: game.score.elapsed,
    );
    final drums = _ramp(intensity, Tuning.drumsInFrom, Tuning.drumsInTo);
    final lead = _ramp(intensity, Tuning.leadInFrom, Tuning.leadInTo);
    final k = 1 - pow(1 - Tuning.musicSmoothing, dt * 60).toDouble();
    _mDrums += (drums * Tuning.musicDrumsVolume - _mDrums) * k;
    _mLead += (lead * Tuning.musicLeadVolume - _mLead) * k;
    _sl
      ..setVolume(_drumsH!, _mDrums)
      ..setVolume(_leadH!, _mLead);
  }

  /// 0..1 mix of how full the arena is, the live combo and run length.
  static double runIntensity({
    required int enemies,
    required int cap,
    required int combo,
    required double elapsed,
  }) {
    final crowd = cap > 0 ? (enemies / cap).clamp(0.0, 1.0) : 0.0;
    final chain = (combo / Tuning.intensityFullCombo).clamp(0.0, 1.0);
    final time = (elapsed / Tuning.intensityFullTime).clamp(0.0, 1.0);
    return (crowd * Tuning.intensityEnemyWeight +
            chain * Tuning.intensityComboWeight +
            time * Tuning.intensityTimeWeight)
        .clamp(0.0, 1.0);
  }

  static double _ramp(double v, double from, double to) =>
      ((v - from) / (to - from)).clamp(0.0, 1.0);

  @override
  void onRemove() {
    if (_ready) {
      _sl
        ..stop(_engineH!)
        ..stop(_screechH!)
        ..stop(_baseH!)
        ..stop(_drumsH!)
        ..stop(_leadH!);
    }
    _ready = false;
    super.onRemove();
  }
}
