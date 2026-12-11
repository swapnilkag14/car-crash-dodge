import 'dart:ui';

import 'package:crash_arena/game/effects/alpha_paints.dart';
import 'package:crash_arena/game/effects/particle_pool.dart';
import 'package:flutter_test/flutter_test.dart';

ParticlePool _pool(int capacity) => ParticlePool(
  capacity: capacity,
  palettes: [AlphaPaints(const Color(0xFFFFFFFF))],
  drag: 1,
);

void _emit(ParticlePool p, double life) =>
    p.emit(x: 0, y: 0, life: life, startRadius: 1, endRadius: 1, alpha: 1);

void main() {
  test('never grows past capacity', () {
    final p = _pool(4);
    for (var i = 0; i < 10; i++) {
      _emit(p, 1);
    }
    expect(p.count, 4);
  });

  test('expired particles free their slots', () {
    final p = _pool(4);
    _emit(p, 0.1);
    _emit(p, 1);
    _emit(p, 0.1);
    p.update(0.2);
    expect(p.count, 1);
    _emit(p, 1);
    expect(p.count, 2);
  });
}
