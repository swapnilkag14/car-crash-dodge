import 'dart:math';

import 'package:flame/components.dart';

import '../components/obstacle.dart';
import '../config/tuning.dart';
import '../crash_game.dart';

/// Fills the endless arena with obstacles, chunk by chunk.
///
/// Each chunk's layout comes from a Random seeded by (run seed, chunk x, y),
/// so a chunk looks the same every time it reloads during a run. Chunks near
/// the camera are loaded; far ones send their obstacles back to the pools.
/// Destroyed obstacles are remembered by id so they don't come back.
class ObstacleField extends Component with HasGameReference<CrashGame> {
  ObstacleField({Random? random}) : _rng = random ?? Random();

  final Random _rng;
  int _seed = 0;

  final Map<ObstacleKind, List<Obstacle>> _free = {
    for (final k in ObstacleKind.values) k: <Obstacle>[],
  };

  /// Loaded chunk key → its live obstacles.
  final Map<int, List<Obstacle>> _chunks = {};
  final Set<int> _destroyed = {};
  final List<int> _toUnload = [];

  /// Re-check which chunks to load at most this often (seconds).
  static const double _checkInterval = 0.2;
  double _checkTimer = 0;

  static const int _chunkSpan = 1 << 15; // chunk coords fit in 16 bits each
  static const int _maxPerChunk = 64;

  @override
  Future<void> onLoad() async {
    for (final k in ObstacleKind.values) {
      for (var i = 0; i < Tuning.obstaclePoolPerKind; i++) {
        _free[k]!.add(Obstacle(k, onReleased: _release));
      }
    }
    _seed = _rng.nextInt(1 << 30);
  }

  void _release(Obstacle o) {
    _chunks[_chunkOfId(o.id)]?.remove(o);
    _free[o.kind]!.add(o);
  }

  void markDestroyed(int id) => _destroyed.add(id);

  /// New layout: recycle everything and pick a new seed.
  void reset() {
    for (final list in _chunks.values) {
      for (final o in List<Obstacle>.of(list)) {
        o.recycle();
      }
    }
    _chunks.clear();
    _destroyed.clear();
    _seed = _rng.nextInt(1 << 30);
    _checkTimer = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _checkTimer -= dt;
    if (_checkTimer > 0) return;
    _checkTimer = _checkInterval;

    final view = game.camera.visibleWorldRect;
    const cs = Tuning.chunkSize;
    const m = Tuning.chunkLoadMargin;
    final minX = ((view.left - m) / cs).floor();
    final maxX = ((view.right + m) / cs).floor();
    final minY = ((view.top - m) / cs).floor();
    final maxY = ((view.bottom + m) / cs).floor();

    _toUnload.clear();
    for (final key in _chunks.keys) {
      final cx = _keyX(key);
      final cy = _keyY(key);
      if (cx < minX || cx > maxX || cy < minY || cy > maxY) _toUnload.add(key);
    }
    for (final key in _toUnload) {
      final list = _chunks.remove(key)!;
      for (final o in List<Obstacle>.of(list)) {
        o.recycle();
      }
    }

    for (var cx = minX; cx <= maxX; cx++) {
      for (var cy = minY; cy <= maxY; cy++) {
        final key = _key(cx, cy);
        if (!_chunks.containsKey(key)) _loadChunk(cx, cy, key);
      }
    }
  }

  void _loadChunk(int cx, int cy, int key) {
    final list = <Obstacle>[];
    _chunks[key] = list;
    final r = Random(_seed ^ (key * 0x9E3779B1));
    final count =
        Tuning.obstaclesPerChunkMin +
        r.nextInt(
          Tuning.obstaclesPerChunkMax - Tuning.obstaclesPerChunkMin + 1,
        );
    const cs = Tuning.chunkSize;
    for (var i = 0; i < count; i++) {
      // Always draw the same random numbers so layouts are stable.
      final x = (cx + r.nextDouble()) * cs;
      final y = (cy + r.nextDouble()) * cs;
      final kind = _pickKind(r.nextDouble());
      final rot = r.nextDouble() * 2 * pi;
      final id = key * _maxPerChunk + i;

      if (_destroyed.contains(id)) continue;
      if (x * x + y * y <
          Tuning.obstacleSafeRadius * Tuning.obstacleSafeRadius) {
        continue;
      }
      final pool = _free[kind]!;
      if (pool.isEmpty) continue;
      final o = pool.removeLast()..place(x, y, id, rot);
      list.add(o);
      game.world.add(o);
    }
  }

  /// Obstacle mix comes from the current arena.
  ObstacleKind _pickKind(double roll) {
    final a = game.arena;
    final total = a.rockWeight + a.barrelWeight + a.coneWeight + a.oilWeight;
    var v = roll * total;
    if ((v -= a.rockWeight) < 0) return ObstacleKind.rock;
    if ((v -= a.barrelWeight) < 0) return ObstacleKind.barrel;
    if ((v -= a.coneWeight) < 0) return ObstacleKind.cone;
    return ObstacleKind.oil;
  }

  static int _key(int cx, int cy) =>
      (cx + _chunkSpan) * (_chunkSpan * 2) + (cy + _chunkSpan);
  static int _keyX(int key) => key ~/ (_chunkSpan * 2) - _chunkSpan;
  static int _keyY(int key) => key % (_chunkSpan * 2) - _chunkSpan;
  static int _chunkOfId(int id) => id ~/ _maxPerChunk;
}
