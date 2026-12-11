import 'package:flame/components.dart';

import '../components/enemy_car.dart';
import '../components/obstacle.dart';
import '../components/player_car.dart';
import '../config/tuning.dart';
import '../crash_game.dart';

/// Every contact rule in one place:
///
/// | contact            | result                                             |
/// |--------------------|----------------------------------------------------|
/// | enemy ↔ enemy      | both wrecked (+coins); a truck survives and wrecks the other |
/// | enemy ↔ player     | player hit (shield blocks); enemy wrecked unless truck |
/// | enemy ↔ rock       | enemy wrecked (+coins)                             |
/// | enemy ↔ barrel/cone| obstacle smashed; enemy wrecked (+coins) unless truck |
/// | player ↔ rock      | bounce + hit                                       |
/// | player ↔ barrel/cone | obstacle smashed + hit                           |
/// | bomb car wrecked   | blast: wrecks enemies (+coins) and hits the player in range |
class CrashRules {
  CrashRules(this.game);

  final CrashGame game;
  final Vector2 _mid = Vector2.zero();

  void enemyContact(EnemyCar e, PositionComponent other) {
    if (other is EnemyCar) {
      if (other.alive) _enemyVsEnemy(e, other);
    } else if (other is PlayerCar) {
      _enemyVsPlayer(e);
    } else if (other is Obstacle) {
      _enemyVsObstacle(e, other);
    }
  }

  void _enemyVsEnemy(EnemyCar a, EnemyCar b) {
    final aSurvives = a.survivesCrashes && !b.survivesCrashes;
    final bSurvives = b.survivesCrashes && !a.survivesCrashes;
    _mid
      ..setFrom(a.position)
      ..add(b.position)
      ..scale(0.5);
    if (!aSurvives) wreck(a);
    if (!bSurvives) wreck(b);
    game.audio.playCrash();
    game.haptics.medium();
    game.cameraRig.shake(Tuning.shakeOnEnemyCrash);
    game.rewardCrash();
  }

  void _enemyVsPlayer(EnemyCar e) {
    final player = game.player;
    if (player.isDestroyed) return; // enemies pass through the wreck
    final result = player.takeHit(e.position);
    if (!e.survivesCrashes) wreck(e);
    _afterPlayerHit(result);
  }

  void _enemyVsObstacle(EnemyCar e, Obstacle o) {
    if (!o.alive || !o.isHazard) return;
    if (o.isSolid || !e.survivesCrashes) wreck(e);
    if (!o.isSolid) _smash(o);
    game.audio.playCrash();
    game.haptics.medium();
    game.cameraRig.shake(Tuning.shakeOnEnemyCrash);
    if (!e.alive) game.rewardCrash();
  }

  /// Called by an obstacle the player touched.
  void playerHitsObstacle(Obstacle o) {
    final player = game.player;
    if (player.isDestroyed || !o.alive) return;
    if (o.isSolid) player.bounceOff(o.position, o.radius);
    final result = player.takeHit(o.position);
    if (!o.isSolid) _smash(o);
    if (result == HitResult.ignored && o.isSolid) {
      game.audio.playCrash();
      game.haptics.light();
    }
    _afterPlayerHit(result);
  }

  void _afterPlayerHit(HitResult result) {
    switch (result) {
      case HitResult.damaged:
        game.score.breakDrift();
        game.cameraRig.shake(Tuning.shakeOnPlayerHit);
        game.audio.playHit();
        game.haptics.heavy();
        if (game.player.isDestroyed) game.wreckPlayer();
      case HitResult.blocked:
        game.cameraRig.shake(Tuning.shakeOnEnemyCrash);
        game.audio.playShield();
        game.haptics.light();
        game.showPopup('Shield!', PopupKind.pickup);
      case HitResult.ignored:
        break;
    }
  }

  void _smash(Obstacle o) {
    if (o.kind == ObstacleKind.barrel) {
      game.explosions.explode(o.position.x, o.position.y);
      game.audio.playExplosion();
      game.haptics.medium();
    }
    o.smash();
  }

  /// Destroys [e] with an explosion. Bomb cars also blast their surroundings.
  void wreck(EnemyCar e) {
    if (!e.alive) return;
    e.destroy();
    final x = e.position.x;
    final y = e.position.y;
    game.explosions.explode(x, y);
    game.audio.playExplosion();
    if (e.type == EnemyType.bomb) _blast(x, y);
  }

  void _blast(double x, double y) {
    game.explosions.explode(x, y, scale: Tuning.bombExplosionScale);
    game.cameraRig.shake(Tuning.shakeOnBomb);
    game.haptics.medium();
    const r2 = Tuning.bombBlastRadius * Tuning.bombBlastRadius;

    // Index loop: destroy() doesn't change the list until removal is processed.
    final enemies = game.spawner.active;
    for (var i = 0; i < enemies.length; i++) {
      final e = enemies[i];
      if (!e.alive) continue;
      final dx = e.position.x - x;
      final dy = e.position.y - y;
      if (dx * dx + dy * dy <= r2) {
        wreck(e); // chains into other bombs
        game.rewardCrash();
      }
    }

    final p = game.player;
    final dx = p.position.x - x;
    final dy = p.position.y - y;
    if (dx * dx + dy * dy <= r2) {
      _mid.setValues(x, y);
      _afterPlayerHit(p.takeHit(_mid));
    }
  }
}
