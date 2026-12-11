import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../art/art_atlas.dart';
import '../config/tuning.dart';
import '../crash_game.dart';
import '../effects/wheel_fx.dart';
import '../physics/car_physics.dart';

enum HitResult { ignored, blocked, damaged }

/// The player's car. Drawn from the garage car's sprites: damage frame 0
/// (clean) → 2 (smoking) by HP, frame 3 (burnt husk) once wrecked.
/// Input is fed in each frame by the game.
class PlayerCar extends PositionComponent with HasGameReference<CrashGame> {
  PlayerCar()
    : super(
        size: Vector2(Tuning.carLength, Tuning.carWidth),
        anchor: Anchor.center,
      );

  final CarPhysics physics = CarPhysics(Tuning.player);

  /// Joystick vector (length 0..1), set by the game before update.
  final Vector2 input = Vector2.zero();
  bool handbrake = false;

  int hp = Tuning.playerMaxHp;
  double _invulnerable = 0;
  bool hasShield = false;
  double _magnet = 0;
  double _oil = 0;
  double _smokeBudget = 0;

  bool get isInvulnerable => _invulnerable > 0;
  bool get isDestroyed => hp <= 0;
  bool get hasMagnet => _magnet > 0;
  double get magnetTimeLeft => _magnet;
  bool get isOnOil => _oil > 0;

  final Vector2 _step = Vector2.zero();
  final Vector2 _n = Vector2.zero();
  final MarginSpriteRenderer _sprite = MarginSpriteRenderer(
    Vector2(Tuning.carLength, Tuning.carWidth),
  );
  late List<Sprite> _frames;
  final Paint _shieldPaint = Paint()
    ..color = Palette.shieldRing
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;
  final Paint _magnetPaint = Paint()
    ..color = Palette.magnetRing
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
  late final WheelFx _wheels;

  Vector2 get velocity => physics.velocity;

  @override
  Future<void> onLoad() async {
    add(RectangleHitbox());
    _wheels = WheelFx(skids: game.skidMarks, smoke: game.smoke);
    setCar(game.car);
  }

  /// Switches look and handling to a garage car.
  void setCar(CarSpec spec) {
    physics.tuning = spec.car;
    _frames = [
      for (var d = 0; d < 4; d++) game.atlas.sprite('car_${spec.id}_$d'),
    ];
  }

  /// Applies one hit from something at [from]. A shield absorbs it; during
  /// invulnerability it is ignored. Damaging hits knock the car away.
  HitResult takeHit(Vector2 from) {
    if (isDestroyed || isInvulnerable) return HitResult.ignored;
    _knockFrom(from);
    if (hasShield) {
      hasShield = false;
      _invulnerable = Tuning.shieldBlockInvulnerable;
      return HitResult.blocked;
    }
    hp -= 1;
    _invulnerable = Tuning.invulnerableTime;
    return HitResult.damaged;
  }

  /// Solid round obstacle at [center] with [radius]: push the car out and
  /// reflect the velocity going into it. Happens even while invulnerable.
  void bounceOff(Vector2 center, double radius) {
    _n
      ..setFrom(position)
      ..sub(center);
    if (_n.length2 == 0) _n.setValues(1, 0);
    _n.normalize();
    final into = physics.velocity.dot(_n);
    if (into < 0) {
      physics.velocity.addScaled(_n, -into * Tuning.rockBounce);
    }
    final minDist = radius + Tuning.carWidth / 2;
    position
      ..setFrom(_n)
      ..scale(minDist)
      ..add(center);
  }

  void _knockFrom(Vector2 from) {
    _step
      ..setFrom(position)
      ..sub(from);
    if (_step.length2 > 0) {
      _step.scaleTo(Tuning.knockbackSpeed);
      physics.velocity.add(_step);
    }
  }

  bool repair() {
    if (isDestroyed || hp >= Tuning.playerMaxHp) return false;
    hp += 1;
    return true;
  }

  void giveMagnet() => _magnet = Tuning.magnetDuration;

  /// Called every frame the car overlaps an oil spill.
  void touchOil() => _oil = Tuning.oilLingerTime;

  void reset() {
    hp = Tuning.playerMaxHp;
    _invulnerable = 0;
    hasShield = false;
    _magnet = 0;
    _oil = 0;
    _smokeBudget = 0;
    physics.reset();
    position.setZero();
    angle = 0;
    input.setZero();
    handbrake = false;
    _wheels.reset();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_invulnerable > 0) _invulnerable -= dt;
    if (_magnet > 0) _magnet = max(0, _magnet - dt);
    if (_oil > 0) _oil = max(0, _oil - dt);
    physics.gripOverride = isOnOil ? Tuning.oilGrip : null;
    if (isDestroyed) input.setZero();
    physics.update(dt, input, handbrake: handbrake);
    _step
      ..setFrom(physics.velocity)
      ..scale(dt);
    position.add(_step);
    angle = physics.angle;
    if (!isDestroyed) _wheels.update(dt, position, physics);
    if (hp == 1) _bonnetSmoke(dt);
  }

  /// Thin smoke from the front of a badly damaged car.
  void _bonnetSmoke(double dt) {
    _smokeBudget += Tuning.damageSmokeRate * dt;
    if (_smokeBudget < 1) return;
    _smokeBudget -= 1;
    final c = cos(angle);
    final s = sin(angle);
    final x = position.x + c * Tuning.carLength * 0.3;
    final y = position.y + s * Tuning.carLength * 0.3;
    game.smoke.puff(x, y, velocity.x, velocity.y, 0.7);
  }

  int get _frameIndex =>
      isDestroyed ? 3 : (Tuning.playerMaxHp - hp).clamp(0, 2);

  @override
  void render(Canvas canvas) {
    final c = Offset(size.x / 2, size.y / 2);
    if (!isDestroyed && hasMagnet) {
      canvas.drawCircle(c, Tuning.magnetRingRadius, _magnetPaint);
    }
    if (!isDestroyed &&
        isInvulnerable &&
        (_invulnerable / Tuning.blinkInterval).floor().isOdd) {
      return; // blink
    }
    _sprite.renderWithShadow(canvas, _frames[_frameIndex], angle);
    if (hasShield && !isDestroyed) {
      canvas.drawCircle(c, size.x * Tuning.shieldRingScale, _shieldPaint);
    }
  }
}
