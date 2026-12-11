import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../art/art_atlas.dart';
import '../config/tuning.dart';
import '../crash_game.dart';
import 'player_car.dart';
import 'pooled.dart';

enum PickupKind { coin, shield, repair, nitro, magnet }

/// A collectible. Pooled by [PickupSpawner]; one object can become any kind.
class Pickup extends PositionComponent
    with HasGameReference<CrashGame>, CollisionCallbacks, PooledRemoval {
  Pickup({required this.onReleased})
    : super(
        size: Vector2.all(Tuning.pickupRadius * 2),
        anchor: Anchor.center,
        priority: 5,
      );

  final void Function(Pickup) onReleased;

  PickupKind kind = PickupKind.coin;
  bool alive = false;
  double _age = 0;

  final Vector2 _toPlayer = Vector2.zero();

  late final Map<PickupKind, Sprite> _sprites;
  late final MarginSpriteRenderer _renderer = MarginSpriteRenderer(size);

  @override
  Future<void> onLoad() async {
    add(CircleHitbox(collisionType: CollisionType.passive));
    _sprites = {
      for (final k in PickupKind.values)
        k: game.atlas.sprite('pickup_${k.name}'),
    };
  }

  void spawn(PickupKind k, double x, double y) {
    kind = k;
    position.setValues(x, y);
    _age = 0;
    alive = true;
  }

  void collect() {
    if (!alive) return;
    alive = false;
    releaseToPool();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!alive) return;
    _age += dt;
    if (_age >= Tuning.pickupLifetime) {
      collect(); // expired
      return;
    }

    // Magnet pulls coins toward the player.
    final player = game.player;
    if (kind == PickupKind.coin && player.hasMagnet) {
      _toPlayer
        ..setFrom(player.position)
        ..sub(position);
      final d2 = _toPlayer.length2;
      if (d2 < Tuning.magnetRadius * Tuning.magnetRadius && d2 > 1) {
        _toPlayer.scaleTo(Tuning.magnetPullSpeed * dt);
        position.add(_toPlayer);
      }
    }
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    if (alive && other is PlayerCar && !other.isDestroyed) {
      game.onPickup(this);
    }
  }

  @override
  void onRemove() {
    super.onRemove();
    alive = false;
    onReleased(this);
  }

  @override
  void render(Canvas canvas) {
    if (!alive) return; // collected; removal pending
    final left = Tuning.pickupLifetime - _age;
    if (left < Tuning.pickupBlinkTime &&
        (left / Tuning.pickupBlinkInterval).floor().isOdd) {
      return;
    }
    _renderer.renderWithShadow(canvas, _sprites[kind]!, angle);
  }
}
