import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../components/enemies/bomb_car.dart';
import '../components/enemies/police_car.dart';
import '../components/enemies/rammer_car.dart';
import '../components/enemies/truck_car.dart';
import '../components/enemy_car.dart';
import '../config/tuning.dart';
import '../crash_game.dart';

/// A pending police spawn: direction (radians from the view centre) and time
/// left. The indicator layer flashes an arrow for it.
class SpawnWarning {
  double angle = 0;
  double timeLeft = 0;
  bool get active => timeLeft > 0;
}

/// Spawns pooled enemies just outside the visible area from random
/// directions. Interval shrinks and the cap grows with survival time; new
/// enemy types unlock over time (see [Tuning.enemyTypes]).
class Spawner extends Component with HasGameReference<CrashGame> {
  Spawner({Random? random}) : _rng = random ?? Random();

  final Random _rng;
  final Map<EnemyType, List<EnemyCar>> _free = {
    for (final t in EnemyType.values) t: <EnemyCar>[],
  };
  final Map<EnemyType, int> _alive = {for (final t in EnemyType.values) t: 0};
  final List<EnemyCar> active = [];
  final List<SpawnWarning> warnings = List.generate(
    Tuning.enemyTypes[EnemyType.police]!.maxAlive,
    (_) => SpawnWarning(),
    growable: false,
  );

  double _timer = Tuning.firstSpawnDelay;
  bool enabled = false;

  final Vector2 _spawnPos = Vector2.zero();

  @override
  Future<void> onLoad() async {
    for (final t in EnemyType.values) {
      for (var i = 0; i < Tuning.enemyTypes[t]!.maxAlive; i++) {
        _free[t]!.add(_create(t));
      }
    }
  }

  EnemyCar _create(EnemyType t) {
    final skids = game.skidMarks;
    final smoke = game.smoke;
    return switch (t) {
      EnemyType.chaser => EnemyCar(
        type: t,
        onReleased: _release,
        skids: skids,
        smoke: smoke,
      ),
      EnemyType.police => PoliceCar(
        onReleased: _release,
        skids: skids,
        smoke: smoke,
      ),
      EnemyType.truck => TruckCar(
        onReleased: _release,
        skids: skids,
        smoke: smoke,
      ),
      EnemyType.rammer => RammerCar(
        onReleased: _release,
        skids: skids,
        smoke: smoke,
      ),
      EnemyType.bomb => BombCar(
        onReleased: _release,
        skids: skids,
        smoke: smoke,
      ),
    };
  }

  /// 0 at run start → 1 after [Tuning.difficultyRampTime].
  double get difficulty =>
      (game.score.elapsed / Tuning.difficultyRampTime).clamp(0.0, 1.0);

  double get currentInterval =>
      Tuning.spawnIntervalStart +
      (Tuning.spawnIntervalMin - Tuning.spawnIntervalStart) * difficulty;

  int get currentCap =>
      (Tuning.maxEnemiesStart +
              (Tuning.maxEnemiesEnd - Tuning.maxEnemiesStart) * difficulty)
          .round();

  int get _pendingCount {
    var n = 0;
    for (final w in warnings) {
      if (w.active) n++;
    }
    return n;
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Pending police: count down, then spawn from the warned direction.
    for (final w in warnings) {
      if (!w.active) continue;
      w.timeLeft -= dt;
      if (w.timeLeft <= 0 && enabled) _spawn(EnemyType.police, w.angle);
    }

    if (!enabled) return;
    _timer -= dt;
    if (_timer > 0) return;
    _timer = currentInterval;
    if (active.length + _pendingCount >= currentCap) return;

    final type = _pickType();
    if (type == null) return;
    final angle = _rng.nextDouble() * 2 * pi;
    if (type == EnemyType.police) {
      for (final w in warnings) {
        if (w.active) continue;
        w
          ..angle = angle
          ..timeLeft = Tuning.policeWarningTime;
        game.audio.playSiren();
        return;
      }
      return;
    }
    _spawn(type, angle);
  }

  EnemyType? _pickType() {
    final t = game.score.elapsed;
    var total = 0.0;
    for (final type in EnemyType.values) {
      total += _weightOf(type, t);
    }
    if (total <= 0) return null;
    var v = _rng.nextDouble() * total;
    for (final type in EnemyType.values) {
      v -= _weightOf(type, t);
      if (v < 0) return type;
    }
    return null;
  }

  double _weightOf(EnemyType type, double elapsed) {
    final s = Tuning.enemyTypes[type]!;
    if (elapsed < s.unlockTime) return 0;
    var used = _alive[type]!;
    if (type == EnemyType.police) used += _pendingCount;
    if (used >= s.maxAlive || _free[type]!.isEmpty) return 0;
    return s.weight;
  }

  void _spawn(EnemyType type, double angle) {
    final pool = _free[type]!;
    if (pool.isEmpty) return;
    final view = game.camera.visibleWorldRect;
    final center = view.center;
    final radius =
        sqrt(view.width * view.width + view.height * view.height) / 2 +
        Tuning.spawnMargin;
    _spawnPos.setValues(
      center.dx + cos(angle) * radius,
      center.dy + sin(angle) * radius,
    );

    final enemy = pool.removeLast();
    enemy.physics.surfaceGrip = game.arena.gripScale;
    enemy.spawn(_spawnPos, game.player.position);
    active.add(enemy);
    _alive[type] = _alive[type]! + 1;
    game.world.add(enemy);
  }

  /// Spawns one enemy of [type] right now (tests only).
  @visibleForTesting
  void spawnForTest(EnemyType type) => _spawn(type, 0);

  void _release(EnemyCar enemy) {
    active.remove(enemy);
    _alive[enemy.type] = _alive[enemy.type]! - 1;
    _free[enemy.type]!.add(enemy);
  }

  /// Removes every active enemy (they return to the pool) and resets timing.
  void reset() {
    for (final e in List<EnemyCar>.of(active)) {
      e.destroy();
    }
    for (final w in warnings) {
      w.timeLeft = 0;
    }
    _timer = Tuning.firstSpawnDelay;
  }
}
