import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../art/art_atlas.dart';
import '../config/tuning.dart';
import '../crash_game.dart';
import '../effects/tyre_smoke.dart';
import '../effects/wheel_fx.dart';
import '../physics/car_physics.dart';
import 'pooled.dart';
import 'skid_marks.dart';

/// Base enemy (and the basic Chaser). Pooled per type by [Spawner]: activated
/// with [spawn]; [destroy] removes it and [onRemove] returns it to the pool.
///
/// Subclasses change behaviour by overriding [drive], [survivesCrashes] and
/// [frameIndex] / [spritePaint]. Contact rules live in `CrashRules`.
class EnemyCar extends PositionComponent
    with HasGameReference<CrashGame>, CollisionCallbacks, PooledRemoval {
  EnemyCar({
    required this.type,
    required this.onReleased,
    required SkidMarks skids,
    required TyreSmoke smoke,
    List<String>? frameNames,
  }) : spec = Tuning.enemyTypes[type]!,
       physics = CarPhysics(Tuning.enemyTypes[type]!.car),
       _wheels = WheelFx(
         skids: skids,
         smoke: smoke,
         leavesSkids: Tuning.enemySkidMarks,
         length: Tuning.enemyTypes[type]!.length,
         width: Tuning.enemyTypes[type]!.width,
       ),
       _frameNames = frameNames ?? ['enemy_${type.name}'],
       _renderer = MarginSpriteRenderer(
         Vector2(
           Tuning.enemyTypes[type]!.length,
           Tuning.enemyTypes[type]!.width,
         ),
       ),
       super(
         size: Vector2(
           Tuning.enemyTypes[type]!.length,
           Tuning.enemyTypes[type]!.width,
         ),
         anchor: Anchor.center,
       );

  final EnemyType type;
  final EnemyTypeTuning spec;
  final void Function(EnemyCar) onReleased;
  final CarPhysics physics;
  final List<String> _frameNames;
  final MarginSpriteRenderer _renderer;
  late final List<Sprite> _frames;
  final WheelFx _wheels;

  /// False once destroyed, so a crash is only counted once even though both
  /// cars receive the collision callback.
  bool alive = false;

  /// Seconds since spawn; handy for blinking lights.
  double age = 0;

  final Vector2 input = Vector2.zero();
  final Vector2 _step = Vector2.zero();

  /// Trucks plough through other enemies and survive.
  bool get survivesCrashes => false;

  @override
  Future<void> onLoad() async {
    add(RectangleHitbox());
    _frames = [for (final n in _frameNames) game.atlas.sprite(n)];
  }

  /// Places the enemy at [at], facing the player, already moving.
  void spawn(Vector2 at, Vector2 playerPos) {
    position.setFrom(at);
    final heading = atan2(playerPos.y - at.y, playerPos.x - at.x);
    physics.reset(heading: heading);
    physics.velocity
      ..setValues(cos(heading), sin(heading))
      ..scale(physics.tuning.maxSpeed * Tuning.enemySpawnSpeedRatio);
    angle = heading;
    age = 0;
    _wheels.reset();
    onSpawn();
    alive = true;
  }

  /// Per-type state reset.
  void onSpawn() {}

  /// Removes the enemy (no-op if already destroyed). No effects; use
  /// `CrashRules.wreck` for an explosion.
  void destroy() {
    if (!alive) return;
    alive = false;
    releaseToPool();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!alive) return;
    age += dt;

    final player = game.player;
    _step
      ..setFrom(player.position)
      ..sub(position);
    if (_step.length2 >
        Tuning.enemyDespawnDistance * Tuning.enemyDespawnDistance) {
      destroy();
      return;
    }

    drive(dt);
    _step
      ..setFrom(physics.velocity)
      ..scale(dt);
    position.add(_step);
    angle = physics.angle;
    _wheels.update(dt, position, physics);
  }

  /// Default AI: full throttle toward a point slightly ahead of the player.
  void drive(double dt) {
    chaseInput(input);
    physics.update(dt, input, handbrake: false);
  }

  /// Unit vector toward the player's predicted position.
  void chaseInput(Vector2 out) {
    final player = game.player;
    out
      ..setFrom(player.velocity)
      ..scale(Tuning.enemyLeadTime)
      ..add(player.position)
      ..sub(position);
    if (out.length2 > 0) out.normalize();
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    if (alive) game.rules.enemyContact(this, other);
  }

  @override
  void onRemove() {
    super.onRemove();
    alive = false;
    onReleased(this);
  }

  @override
  void render(Canvas canvas) {
    if (!alive) return; // wrecked; removal pending
    _renderer.renderWithShadow(
      canvas,
      _frames[frameIndex],
      angle,
      paint: spritePaint,
    );
  }

  /// Which sprite frame to draw (police lights, bomb fuse).
  int get frameIndex => 0;

  /// Optional paint override (rammer flash). Null = normal.
  Paint? get spritePaint => null;
}
