import 'dart:math';

import 'package:flame/components.dart';

import '../config/tuning.dart';
import '../crash_game.dart';
import '../effects/explosion.dart';

/// Nitro meter: charges over time (faster while drifting); when full, the
/// button fires a short boost. A nitro pickup fills it instantly.
class NitroSystem extends Component with HasGameReference<CrashGame> {
  NitroSystem({Random? random}) : _rng = random ?? Random();

  final Random _rng;

  /// 0..1.
  double charge = 0;
  double _active = 0;
  double _flameBudget = 0;

  bool get isReady => charge >= 1 && !isActive;
  bool get isActive => _active > 0;

  void fill() => charge = 1;

  /// Fires the boost if the meter is full. Returns true if it fired.
  bool fire() {
    if (!isReady || game.player.isDestroyed) return false;
    charge = 0;
    _active = Tuning.nitroDuration;
    game.onNitroFired();
    return true;
  }

  void reset() {
    charge = 0;
    _active = 0;
    _flameBudget = 0;
    _applyToPlayer(false);
  }

  @override
  void update(double dt) {
    super.update(dt);
    final player = game.player;
    if (isActive) {
      _active -= dt;
      _applyToPlayer(_active > 0 && !player.isDestroyed);
      _emitFlame(dt);
      return;
    }
    if (!game.isPlaying) return;
    final drifting = player.physics.slipAmount > Tuning.skidSlipThreshold;
    charge = min(
      1,
      charge +
          dt *
              (drifting ? Tuning.nitroDriftChargeRate : Tuning.nitroChargeRate),
    );
  }

  void _applyToPlayer(bool on) {
    final ph = game.player.physics;
    ph.speedScale = on ? Tuning.nitroSpeedScale : 1;
    ph.accelScale = on ? Tuning.nitroAccelScale : 1;
    ph.forceThrottle = on;
  }

  void _emitFlame(double dt) {
    final player = game.player;
    if (player.isDestroyed) return;
    _flameBudget += Tuning.nitroFlameRate * dt;
    final ph = player.physics;
    final c = cos(ph.angle);
    final s = sin(ph.angle);
    final tailX = player.position.x - c * Tuning.carLength / 2;
    final tailY = player.position.y - s * Tuning.carLength / 2;
    while (_flameBudget >= 1) {
      _flameBudget -= 1;
      final spread = (_rng.nextDouble() - 0.5) * 0.6;
      final sp = Tuning.nitroFlameSpeed * (0.6 + 0.4 * _rng.nextDouble());
      game.explosions.emit(
        x: tailX,
        y: tailY,
        vx: ph.velocity.x - cos(ph.angle + spread) * sp,
        vy: ph.velocity.y - sin(ph.angle + spread) * sp,
        life: Tuning.nitroFlameLife,
        startRadius: Tuning.nitroFlameRadius,
        endRadius: 1,
        alpha: 0.9,
        color: _rng.nextBool()
            ? Explosions.nitroColorA
            : Explosions.nitroColorB,
      );
    }
  }
}
