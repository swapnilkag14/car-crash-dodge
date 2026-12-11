import 'dart:math';

import 'package:flame/components.dart';

import '../config/tuning.dart';

/// Arcade drift physics shared by the player and enemies.
///
/// Frame-rate independent: per-frame damping factors are applied as
/// `pow(factor, dt * 60)`. Uses scratch vectors so it allocates nothing per frame.
class CarPhysics {
  CarPhysics(this.tuning);

  CarTuning tuning;

  final Vector2 velocity = Vector2.zero();

  /// Heading in radians, kept in -pi..pi. 0 = facing +x.
  double angle = 0;

  /// 0..1, drives skid marks, smoke and screech volume.
  double slipAmount = 0;
  bool isDrifting = false;

  /// Multipliers for nitro (1 = normal).
  double speedScale = 1;
  double accelScale = 1;

  /// Forces full throttle along the nose (nitro), whatever the input length.
  bool forceThrottle = false;

  /// When set (oil), replaces both grip values. Closer to 1 = slipperier.
  double? gripOverride;

  /// Arena surface grip (ArenaSpec.gripScale). Not cleared by [reset].
  double surfaceGrip = 1;

  final Vector2 _forward = Vector2.zero();
  final Vector2 _right = Vector2.zero();
  final Vector2 _scratch = Vector2.zero();

  double get speed => velocity.length;

  /// [input] is a direction vector with length 0..1 (joystick or AI).
  void update(double dt, Vector2 input, {required bool handbrake}) {
    final t = tuning;
    final maxSpeed = t.maxSpeed * speedScale;
    final inputLen = input.length.clamp(0.0, 1.0);
    final throttle = forceThrottle ? 1.0 : inputLen;

    // Steer toward the input direction; steering is weaker at low speed.
    if (inputLen > t.steerDeadzone) {
      final target = atan2(input.y, input.x);
      final diff = _wrapAngle(target - angle);
      final maxStep = t.turnSpeed * dt;
      final speedFactor = (velocity.length / t.maxSpeed).clamp(
        t.minSteerFactor,
        1.0,
      );
      angle = _wrapAngle(angle + diff.clamp(-maxStep, maxStep) * speedFactor);
    }

    _forward.setValues(cos(angle), sin(angle));
    _right.setValues(-_forward.y, _forward.x);

    // Accelerate along the nose.
    _scratch
      ..setFrom(_forward)
      ..scale(t.acceleration * accelScale * throttle * dt);
    velocity.add(_scratch);

    // Split into forward + sideways; damp sideways by grip.
    final fwdSpeed = velocity.dot(_forward);
    var sideSpeed = velocity.dot(_right);

    final hardTurn =
        sideSpeed.abs() > t.hardTurnSideSpeed &&
        fwdSpeed > t.maxSpeed * t.hardTurnForwardRatio;
    isDrifting = handbrake || hardTurn;
    final baseGrip = gripOverride ?? (isDrifting ? t.driftGrip : t.normalGrip);
    // Surface: scale how much sideways speed grip removes (snow < 1).
    final grip = 1 - (1 - baseGrip) * surfaceGrip;
    sideSpeed *= pow(grip, dt * 60).toDouble();

    velocity
      ..setFrom(_forward)
      ..scale(fwdSpeed);
    _scratch
      ..setFrom(_right)
      ..scale(sideSpeed);
    velocity.add(_scratch);

    velocity.scale(pow(t.drag, dt * 60).toDouble());
    // Soft cap: above max speed (nitro ending, knockback) decay toward it
    // instead of snapping.
    final len = velocity.length;
    if (len > maxSpeed) {
      final decayed = len * pow(Tuning.overspeedDecay, dt * 60).toDouble();
      velocity.scaleTo(max(maxSpeed, decayed));
    }

    slipAmount = (sideSpeed.abs() / t.slipFullSideSpeed).clamp(0.0, 1.0);
  }

  void reset({double heading = 0}) {
    velocity.setZero();
    angle = _wrapAngle(heading);
    slipAmount = 0;
    isDrifting = false;
    speedScale = 1;
    accelScale = 1;
    forceThrottle = false;
    gripOverride = null;
  }

  /// Wraps to -pi..pi. Dart's % is non-negative for a positive divisor.
  static double _wrapAngle(double a) => (a + pi) % (2 * pi) - pi;
}
