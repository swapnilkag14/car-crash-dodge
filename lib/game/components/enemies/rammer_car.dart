import 'dart:math';
import 'dart:ui';

import '../../config/tuning.dart';
import '../enemy_car.dart';

enum _RamState { chase, aim, dash, cooldown }

/// Chases until close, brakes and aims (flashing), then dashes in a straight
/// line. After a cooldown it chases again.
class RammerCar extends EnemyCar {
  RammerCar({
    required super.onReleased,
    required super.skids,
    required super.smoke,
  }) : super(type: EnemyType.rammer);

  _RamState _state = _RamState.chase;
  double _timer = 0;

  /// Tints the sprite white while it aims (telegraph).
  static final Paint _flash = Paint()
    ..filterQuality = FilterQuality.medium
    ..colorFilter = const ColorFilter.mode(
      Palette.rammerAim,
      BlendMode.srcATop,
    );

  @override
  void onSpawn() {
    _state = _RamState.chase;
    _timer = 0;
  }

  @override
  void drive(double dt) {
    final player = game.player;
    final frames = dt * 60;
    switch (_state) {
      case _RamState.chase:
      case _RamState.cooldown:
        super.drive(dt);
        if (_state == _RamState.cooldown) {
          _timer -= dt;
          if (_timer <= 0) _state = _RamState.chase;
        } else if (position.distanceToSquared(player.position) <
            Tuning.rammerTriggerDistance * Tuning.rammerTriggerDistance) {
          _state = _RamState.aim;
          _timer = Tuning.rammerAimTime;
        }
      case _RamState.aim:
        // Brake hard and turn the nose straight at the player.
        physics.velocity.scale(pow(Tuning.rammerBrakeDrag, frames).toDouble());
        final target = atan2(
          player.position.y - position.y,
          player.position.x - position.x,
        );
        final diff = _wrap(target - physics.angle);
        final maxStep = Tuning.rammerAimTurnSpeed * dt;
        physics.angle = _wrap(physics.angle + diff.clamp(-maxStep, maxStep));
        physics.slipAmount = 0;
        _timer -= dt;
        if (_timer <= 0) {
          _state = _RamState.dash;
          _timer = Tuning.rammerDashTime;
        }
      case _RamState.dash:
        physics.velocity
          ..setValues(cos(physics.angle), sin(physics.angle))
          ..scale(Tuning.rammerDashSpeed);
        physics.slipAmount = 0;
        _timer -= dt;
        if (_timer <= 0) {
          _state = _RamState.cooldown;
          _timer = Tuning.rammerCooldown;
        }
    }
  }

  @override
  Paint? get spritePaint =>
      _state == _RamState.aim &&
          (_timer / Tuning.rammerFlashInterval).floor().isEven
      ? _flash
      : null;

  static double _wrap(double a) => (a + pi) % (2 * pi) - pi;
}
