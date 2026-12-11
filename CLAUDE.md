# CLAUDE.md — Crash Arena (working title)

Project instructions for Claude Code. Read this whole file before writing any code.
Work **one milestone at a time**, in order. Do not start the next milestone until the
current one runs on a real device and its acceptance criteria pass.

---

## 1. Game summary

A top-down, endless-survival arcade car game for Android (iOS later), monetized with ads.

- The player drives a car on an open arena using an on-screen **joystick**.
  - Joystick **direction** = where the car steers toward.
  - Joystick **distance from center** = throttle (speed).
  - A **drift button** (handbrake) lowers grip for deliberate drifts.
- The car has **arcade drift physics** (it slides sideways in hard turns).
- The **camera follows the car** smoothly, looking slightly ahead in the direction of
  travel. The camera never rotates and never tilts (pure top-down view).
- **Enemy cars** spawn off-screen from all directions and chase the player.
  Enemies use the same drift physics but turn worse, so they overshoot sharp turns.
- Enemy hits player → player loses 1 HP. **3 hits = car destroyed = game over.**
- Enemy hits enemy, or enemy hits obstacle → enemy explodes, player earns coins.
- Score = survival time + crash bonuses + drift bonus.
- Inspired by the *gameplay loop* of "Missiles!" (planes dodging homing missiles), but
  this game must have its **own name, visual identity, colours and UI**. Do not copy
  that game's assets, layout, or branding.

---

## 2. Tech stack

| Area | Choice |
|---|---|
| Framework | Flutter (latest stable), Dart |
| Game engine | `flame` |
| Collisions | Flame hitboxes (`CircleHitbox`, `RectangleHitbox`) + `HasCollisionDetection`. No Forge2D. |
| Audio (loops with live pitch/volume) | `flutter_soloud` |
| Audio (simple one-shots / music) | `flutter_soloud` or `flame_audio` |
| Local save | `hive` (or `shared_preferences` for tiny data) |
| Ads (Milestone 6+) | `google_mobile_ads` (AdMob) |
| Analytics / crashes (Milestone 6+) | `firebase_core`, `firebase_analytics`, `firebase_crashlytics`, `firebase_remote_config` |
| Leaderboards (later) | `games_services` |
| Menus / HUD / shop | Regular Flutter widgets via Flame `overlays` |

**Before using any package API, check its current version's docs on pub.dev.** Flame and
flutter_soloud APIs change between versions; adapt the reference code below to the
installed version rather than forcing it.

Do **not** use GetX or any state-management package inside the game loop. Game state
lives in the `FlameGame`. Flutter overlays read state from the game instance.

---

## 3. Project structure

```
lib/
  main.dart
  game/
    crash_game.dart            # FlameGame: world, camera, spawner, game state
    config/
      tuning.dart              # ALL gameplay numbers live here (speeds, grip, spawn rates)
    physics/
      car_physics.dart         # shared drift physics (player + enemies)
    components/
      player_car.dart
      enemy_car.dart
      obstacle.dart
      pickup.dart
      skid_marks.dart
      ground.dart              # background grid / tiled surface
      offscreen_indicator.dart
    systems/
      spawner.dart
      score_system.dart
      audio_system.dart
      camera_rig.dart          # look-ahead target, shake, speed zoom
    effects/
      explosion.dart
      tyre_smoke.dart
  ui/
    overlays/
      hud.dart                 # HP, timer, score, coins
      drift_button.dart
      game_over.dart
      pause_menu.dart
      main_menu.dart
  services/
    save_service.dart
    ads_service.dart           # Milestone 6
    analytics_service.dart     # Milestone 6
assets/
  images/                      # sprite atlases (Milestone 5)
  audio/
```

---

## 4. Coding rules

- Every tunable number goes in `game/config/tuning.dart`. No magic numbers in components.
- All physics must be **frame-rate independent** (use `dt`, and `pow(factor, dt * 60)` for damping).
- Use **object pooling** for enemies, particles and skid-mark segments. Do not allocate
  new objects every frame in hot paths.
- Keep components small and single-purpose.
- Run `flutter analyze` after each milestone; fix all errors and warnings.
- Use placeholder shapes (`RectangleComponent`, `CircleComponent`) until Milestone 5.
  **Do not create or request art before Milestone 5.**
- Portrait orientation only. Lock orientation in `main.dart`.
- Target 60 FPS on a mid-range Android phone.

---

## 5. Reference: drift physics

Use this as the starting point for `car_physics.dart`. Expose all constants via `tuning.dart`.

```dart
import 'dart:math';
import 'package:flame/components.dart';

class CarPhysics {
  Vector2 velocity = Vector2.zero();
  double angle = 0; // heading in radians

  double maxSpeed;
  double acceleration;
  double turnSpeed;     // rad/s at full speed
  double normalGrip;    // lateral damping per 60fps frame; lower = more grip
  double driftGrip;     // closer to 1 = more slide
  double drag;

  double slipAmount = 0; // 0..1 → skid marks, smoke, tyre screech volume
  bool isDrifting = false;

  CarPhysics({
    this.maxSpeed = 420,
    this.acceleration = 600,
    this.turnSpeed = 3.2,
    this.normalGrip = 0.90,
    this.driftGrip = 0.985,
    this.drag = 0.985,
  });

  /// [input] is a direction vector with length 0..1 (joystick or AI).
  void update(double dt, Vector2 input, bool handbrake) {
    final throttle = input.length.clamp(0.0, 1.0);
    final forward = Vector2(cos(angle), sin(angle));
    final right = Vector2(-forward.y, forward.x);

    // Steer toward input direction; steering is weaker at low speed.
    if (throttle > 0.1) {
      final target = atan2(input.y, input.x);
      final diff = (target - angle + pi) % (2 * pi) - pi;
      final speedFactor = (velocity.length / maxSpeed).clamp(0.3, 1.0);
      angle += diff.clamp(-turnSpeed * dt, turnSpeed * dt) * speedFactor;
    }

    // Accelerate along the nose.
    velocity += forward * acceleration * throttle * dt;

    // Split into forward + sideways, damp sideways by grip.
    final fwdSpeed = velocity.dot(forward);
    var sideSpeed = velocity.dot(right);

    final hardTurn = sideSpeed.abs() > 120 && fwdSpeed > maxSpeed * 0.6;
    isDrifting = handbrake || hardTurn;
    final grip = isDrifting ? driftGrip : normalGrip;
    sideSpeed *= pow(grip, dt * 60).toDouble();

    velocity = forward * fwdSpeed + right * sideSpeed;
    velocity *= pow(drag, dt * 60).toDouble();
    if (velocity.length > maxSpeed) velocity.scaleTo(maxSpeed);

    slipAmount = (sideSpeed.abs() / 200).clamp(0.0, 1.0);
  }
}
```

Enemies use the same class with lower `turnSpeed` and higher `driftGrip`, and their
`input` is the normalized vector toward the player (optionally toward a point slightly
ahead of the player for smarter enemies).

---

## 6. Reference: camera

- Follow an invisible `PositionComponent` placed at
  `player.position + player.velocity * lookAheadFactor` (start with 0.35).
- Use `camera.follow(target, maxSpeed: ...)` for smoothing.
- Joystick, drift button and HUD are attached to `camera.viewport` (fixed on screen),
  not to the world.
- Screen shake on player hit and explosions (short, decaying random offset).
- Optional speed zoom: zoom 1.0 at low speed → ~0.9 at max speed, lerped smoothly.

---

## 7. Milestones

### Milestone 1 — Driving feel
- Project setup, folder structure, `tuning.dart`, portrait lock.
- Ground: tiled grid or scattered dots so camera movement is visible.
- Player car (rectangle), Flame `JoystickComponent`, drift button.
- `CarPhysics` integrated. Camera with look-ahead.
- Debug overlay (toggle) showing speed, slipAmount, isDrifting, FPS.

**Done when:** the car accelerates, turns, drifts in hard turns and with the drift button,
the camera follows smoothly, and the game runs at 60 FPS on a real device.

### Milestone 2 — Core loop
- `EnemyCar` with AI input toward the player.
- Spawner: spawns just outside the visible area from random directions; spawn interval
  shrinks over time (difficulty curve in `tuning.dart`); cap on max simultaneous enemies.
- Collisions:
  - enemy ↔ player: player −1 HP, brief invulnerability (~1 s, blinking), knockback.
  - enemy ↔ enemy: both destroyed, +coins, combo counter.
- Player HP = 3. Damage states shown by colour change for now.
- Game over at 0 HP → overlay with score, time, coins, **Restart** button.
- Enemy pooling.

**Done when:** a full run can be played, lost, and restarted without leaks or slowdowns.

### Milestone 3 — Game feel
- Skid marks from both rear wheels when `slipAmount > 0.3`; ring buffer (~400 segments), fade out.
- Tyre smoke particles scaled by `slipAmount`.
- Explosion effect (particles + flash) with screen shake.
- Off-screen indicators (arrows at screen edge) for incoming enemies.
- Audio system:
  - Engine loop: pitch from ~0.8 (idle) to ~1.8 (max speed).
  - Tyre screech loop: volume follows `slipAmount`, smoothed (no abrupt start/stop).
  - One-shots: player hit, enemy crash, explosion, coin.
  - Use placeholder CC0 or generated (jsfxr) sounds; list sources in `assets/audio/CREDITS.md`.
- HUD: HP icons, survival timer, score, coins, combo popup ("Double Crash! ×2").

**Done when:** drifting leaves skid marks and smoke and sounds right; crashes feel impactful.

### Milestone 4 — Content
- Obstacles: rocks, barrels, cones (destroy enemies on contact; damage player on contact),
  oil spill (temporarily lowers player grip).
- Pickups: shield (blocks 1 hit), repair (+1 HP, max 3), nitro (speed burst), coin, magnet.
- Nitro: button with recharge; drifting charges nitro faster.
- Enemy types (introduced over time):
  - Chaser (basic)
  - Police (faster, siren warning before spawning)
  - Truck (slow, heavy, destroys enemies it touches)
  - Rammer (stops, aims, dashes straight)
  - Bomb car (area explosion on crash, hurts player and enemies)
- Scoring: time + crash coins + combo multiplier + drift bonus.
- Main menu, pause menu, best score saved locally.

### Milestone 5 — Art and identity
- Replace placeholder shapes with sprites from a **PNG sprite atlas**
  (vector designs exported at 2x/3x). Strictly top-down views.
- 3–4 damage frames per player car (clean → dented → smoking → destroyed).
- Garage: unlock cars with coins (cosmetic + small stat differences, values in `tuning.dart`).
- 2–3 arenas with different ground textures (e.g. desert, city, snow with lower grip).
- App icon, splash screen, consistent soft flat colour palette, custom font.

### Milestone 6 — Monetization and services
- AdMob via `ads_service.dart` (use **test ad unit IDs** during development):
  - Rewarded: revive once per run with 1 HP; double coins on game over.
  - Interstitial: only after game over, max once every 2–3 runs / ≥90 s, never in first session.
  - Banner: main menu only, never during gameplay.
- "Remove Ads" in-app purchase (later, optional).
- Firebase Analytics events: `run_start`, `run_end` (duration, score, cause), `ad_shown`,
  `ad_rewarded`, `car_unlocked`.
- Crashlytics.
- Remote Config for difficulty curve and ad frequency values.
- Follow Google Play ad policies: no ads interrupting gameplay, no accidental-click placements.

### Milestone 7 — Release prep
- Daily missions, Play Games leaderboard.
- Performance pass on a low-end device.
- Release build signing, store listing assets (screenshots, short video), privacy policy
  (required because of ads).

---

## 8. Ask the developer before

- Adding any package not listed in section 2.
- Changing the control scheme or camera behaviour.
- Anything involving real ad unit IDs, signing keys, Firebase project config or store accounts.
