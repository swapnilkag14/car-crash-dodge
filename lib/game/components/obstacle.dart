import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../art/art_atlas.dart';
import '../config/tuning.dart';
import '../crash_game.dart';
import 'player_car.dart';
import 'pooled.dart';

enum ObstacleKind { rock, barrel, cone, oil }

/// A static arena object. Rocks, barrels and cones wreck enemies and hurt the
/// player; oil lowers the player's grip. Pooled per kind by [ObstacleField].
///
/// Enemy-vs-obstacle contacts are handled on the enemy side; this class
/// handles the player.
class Obstacle extends PositionComponent
    with HasGameReference<CrashGame>, CollisionCallbacks, PooledRemoval {
  Obstacle(this.kind, {required this.onReleased})
    : radius = radiusOf(kind),
      super(
        anchor: Anchor.center,
        priority: kind == ObstacleKind.oil ? -40 : 0,
      ) {
    size = Vector2.all(radius * 2);
  }

  final ObstacleKind kind;
  final double radius;
  final void Function(Obstacle) onReleased;

  /// Stable id (chunk + index) so destroyed obstacles stay gone this run.
  int id = 0;
  bool alive = false;

  late final Sprite _sprite;
  late final MarginSpriteRenderer _renderer = MarginSpriteRenderer(size);

  static double radiusOf(ObstacleKind k) => switch (k) {
    ObstacleKind.rock => Tuning.rockRadius,
    ObstacleKind.barrel => Tuning.barrelRadius,
    ObstacleKind.cone => Tuning.coneRadius,
    ObstacleKind.oil => Tuning.oilRadius,
  };

  /// Rocks are solid and survive; barrels and cones break on contact.
  bool get isSolid => kind == ObstacleKind.rock;
  bool get isHazard => kind != ObstacleKind.oil;

  @override
  Future<void> onLoad() async {
    add(CircleHitbox(radius: radius, collisionType: CollisionType.passive));
    _sprite = game.atlas.sprite('obstacle_${kind.name}');
  }

  void place(double x, double y, int obstacleId, double rotation) {
    position.setValues(x, y);
    // Random rotation for variety; shadows are drawn screen-fixed at runtime.
    angle = rotation;
    id = obstacleId;
    alive = true;
  }

  /// Breaks the obstacle (barrels/cones). Rocks and oil ignore this.
  void smash() {
    if (!alive || isSolid || !isHazard) return;
    alive = false;
    game.obstacles.markDestroyed(id);
    releaseToPool();
  }

  /// Returns to the pool without marking destroyed (chunk unloaded / reset).
  void recycle() {
    if (!alive) return; // already smashed or recycled
    alive = false;
    releaseToPool();
  }

  @override
  void onRemove() {
    super.onRemove();
    alive = false;
    onReleased(this);
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    if (alive && isHazard && other is PlayerCar) {
      game.onPlayerHitObstacle(this);
    }
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (kind == ObstacleKind.oil && other is PlayerCar) other.touchOil();
  }

  @override
  void render(Canvas canvas) {
    if (!alive) return; // smashed; removal pending
    if (kind == ObstacleKind.oil) {
      _renderer.render(canvas, _sprite); // flat on the ground
    } else {
      _renderer.renderWithShadow(canvas, _sprite, angle);
    }
  }
}
