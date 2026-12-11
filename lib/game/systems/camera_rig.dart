import 'dart:math';

import 'package:flame/components.dart';

import '../components/player_car.dart';
import '../config/tuning.dart';

/// Invisible world point the camera follows: the car's position plus a smoothed
/// look-ahead along its velocity, plus screen shake. Also eases the speed zoom,
/// the multi-crash zoom punch and the death-cam zoom.
/// The camera never rotates.
class CameraRig extends PositionComponent {
  CameraRig({required this.player, required this.camera, Random? random})
    : _rng = random ?? Random();

  final PlayerCar player;
  final CameraComponent camera;
  final Random _rng;

  final Vector2 _offset = Vector2.zero();
  final Vector2 _desired = Vector2.zero();

  /// 0..1. Shake offset scales with trauma², so small hits stay subtle.
  double _trauma = 0;
  double _shakeTime = 0;
  double _phaseX = 0;
  double _phaseY = 0;

  @override
  void onMount() {
    super.onMount();
    snapToPlayer();
    camera.follow(this, maxSpeed: Tuning.cameraMaxSpeed);
  }

  /// Adds screen shake (clamped to 1).
  void shake(double amount) {
    if (_trauma == 0) {
      _phaseX = _rng.nextDouble() * 2 * pi;
      _phaseY = _rng.nextDouble() * 2 * pi;
    }
    _trauma = min(1, _trauma + amount);
  }

  /// Extra zoom-in that springs back (multi-crashes). Stacks up to a cap.
  double _punch = 0;

  /// Death cam: look-ahead drops away and the camera zooms in on the wreck.
  bool _deathCam = false;
  double _lastPunch = 0;

  void punch(double amount) =>
      _punch = min(Tuning.comboZoomPunchMax, _punch + amount);

  void focusOnWreck() => _deathCam = true;

  /// Jumps the camera onto the player with no look-ahead (run start/restart).
  void snapToPlayer() {
    _offset.setZero();
    _trauma = 0;
    _punch = 0;
    _lastPunch = 0;
    _deathCam = false;
    position.setFrom(player.position);
    camera.viewfinder
      ..position = player.position
      ..zoom = Tuning.zoomAtRest;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final frames = dt * 60;

    // Look-ahead offset eases toward velocity * factor so drifts don't jerk it.
    _desired
      ..setFrom(player.velocity)
      ..scale(_deathCam ? 0 : Tuning.lookAheadFactor);
    final k = 1 - pow(1 - Tuning.lookAheadSmoothing, frames).toDouble();
    _offset.lerp(_desired, k);
    position
      ..setFrom(player.position)
      ..add(_offset);

    // Screen shake: two out-of-phase sines with non-integer ratios feel random
    // but stay smooth.
    if (_trauma > 0) {
      _shakeTime += dt;
      // Divided by zoom so the shake looks the same size on screen at any
      // zoom level.
      final amp =
          Tuning.shakeMaxOffset * _trauma * _trauma / camera.viewfinder.zoom;
      position.x +=
          amp *
          sin(_shakeTime * Tuning.shakeFrequency + _phaseX) *
          cos(_shakeTime * Tuning.shakeFrequency * 0.71);
      position.y +=
          amp *
          sin(_shakeTime * Tuning.shakeFrequency * 1.13 + _phaseY) *
          cos(_shakeTime * Tuning.shakeFrequency * 0.53);
      _trauma = max(0, _trauma - Tuning.shakeDecay * dt);
    }

    // Speed zoom.
    final speedRatio = (player.physics.speed / player.physics.tuning.maxSpeed)
        .clamp(0.0, 1.0);
    final speedZoom =
        Tuning.zoomAtRest +
        (Tuning.zoomAtMaxSpeed - Tuning.zoomAtRest) * speedRatio;
    final targetZoom = _deathCam ? Tuning.deathCamZoom : speedZoom;
    final z =
        1 -
        pow(
          1 - (_deathCam ? Tuning.deathCamSmoothing : Tuning.zoomSmoothing),
          frames,
        ).toDouble();
    // The punch is applied on top so it snaps in and springs back on its own.
    final vf = camera.viewfinder;
    final base = vf.zoom / (1 + _lastPunch);
    final eased = base + (targetZoom - base) * z;
    _punch *= pow(1 - Tuning.zoomPunchDecay, frames).toDouble();
    if (_punch < 0.001) _punch = 0;
    _lastPunch = _punch;
    vf.zoom = eased * (1 + _punch);
  }
}
