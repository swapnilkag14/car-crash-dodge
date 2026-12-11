import 'dart:math';
import 'dart:ui';

import '../config/tuning.dart';
import 'alpha_paints.dart';
import 'particle_pool.dart';

/// Pooled tyre smoke puffs; grow and fade.
class TyreSmoke extends ParticlePool {
  TyreSmoke({Random? random})
    : _rng = random ?? Random(),
      super(
        capacity: Tuning.smokeParticles,
        palettes: [AlphaPaints(Palette.smoke)],
        drag: Tuning.smokeDrag,
        priority: 10,
      );

  final Random _rng;

  /// Arena-specific smoke colour (dust, snow spray...).
  void setColor(Color color) => palettes[0] = AlphaPaints(color);

  /// One puff at a wheel. [carVx]/[carVy] is the car's velocity.
  void puff(double x, double y, double carVx, double carVy, double intensity) {
    final a = _rng.nextDouble() * 2 * pi;
    final s = _rng.nextDouble() * Tuning.smokeSpread;
    emit(
      x: x,
      y: y,
      vx: carVx * Tuning.smokeInheritVelocity + cos(a) * s,
      vy: carVy * Tuning.smokeInheritVelocity + sin(a) * s,
      life: Tuning.smokeLife * (0.7 + 0.3 * intensity),
      startRadius: Tuning.smokeStartRadius,
      endRadius: Tuning.smokeEndRadius * (0.6 + 0.4 * intensity),
      alpha: Tuning.smokeMaxAlpha * intensity,
    );
  }
}
