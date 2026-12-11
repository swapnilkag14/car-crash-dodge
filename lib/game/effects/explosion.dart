import 'dart:math';

import '../config/tuning.dart';
import 'alpha_paints.dart';
import 'particle_pool.dart';

/// Pooled explosion effect: a bright expanding flash plus sparks.
class Explosions extends ParticlePool {
  Explosions({Random? random})
    : _rng = random ?? Random(),
      super(
        capacity: Tuning.explosionParticles + Tuning.maxFlashes,
        palettes: [
          AlphaPaints(Palette.flash),
          AlphaPaints(Palette.sparkHot),
          AlphaPaints(Palette.sparkWarm),
          AlphaPaints(Palette.sparkDark),
          AlphaPaints(Palette.nitroFlameA),
          AlphaPaints(Palette.nitroFlameB),
        ],
        drag: Tuning.sparkDrag,
        priority: 20,
      );

  static const _flash = 0;
  static const _firstSparkColor = 1;
  static const _sparkColors = 3;

  /// Palette indices for nitro exhaust particles.
  static const nitroColorA = 4;
  static const nitroColorB = 5;

  final Random _rng;

  /// Explosion at (x, y). [scale] > 1 for bigger blasts.
  void explode(double x, double y, {double scale = 1}) {
    emit(
      x: x,
      y: y,
      life: Tuning.flashLife * scale,
      startRadius: Tuning.flashStartRadius * scale,
      endRadius: Tuning.flashEndRadius * scale,
      alpha: 1,
      color: _flash,
    );
    final n = (Tuning.sparksPerExplosion * scale).round();
    for (var i = 0; i < n; i++) {
      final a = _rng.nextDouble() * 2 * pi;
      final s = _lerp(Tuning.sparkSpeedMin, Tuning.sparkSpeedMax) * scale;
      emit(
        x: x,
        y: y,
        vx: cos(a) * s,
        vy: sin(a) * s,
        life: _lerp(Tuning.sparkLifeMin, Tuning.sparkLifeMax),
        startRadius: Tuning.sparkStartRadius * (0.6 + 0.4 * scale),
        endRadius: Tuning.sparkEndRadius,
        alpha: 1,
        color: _firstSparkColor + _rng.nextInt(_sparkColors),
      );
    }
  }

  double _lerp(double a, double b) => a + (b - a) * _rng.nextDouble();
}
