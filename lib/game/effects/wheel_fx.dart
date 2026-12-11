import 'dart:math';

import 'package:flame/components.dart';

import '../components/skid_marks.dart';
import '../config/tuning.dart';
import '../physics/car_physics.dart';
import 'tyre_smoke.dart';

/// Per-car helper that turns slip into skid marks and smoke at the two rear
/// wheels. Holds only the previous wheel positions; allocates nothing per frame.
class WheelFx {
  WheelFx({
    required this.skids,
    required this.smoke,
    this.leavesSkids = true,
    double length = Tuning.carLength,
    double width = Tuning.carWidth,
  }) : _rearX = -length / 2 + Tuning.rearWheelFromTail,
       _sideY = width / 2 - Tuning.wheelInset;

  final SkidMarks skids;
  final TyreSmoke smoke;
  final bool leavesSkids;

  final Vector2 _prevL = Vector2.zero();
  final Vector2 _prevR = Vector2.zero();
  bool _wasSkidding = false;

  /// Accumulated fractional puffs (emission is rate × dt).
  double _puffBudget = 0;

  final double _rearX;
  final double _sideY;

  void reset() {
    _wasSkidding = false;
    _puffBudget = 0;
  }

  void update(double dt, Vector2 carPos, CarPhysics physics) {
    final slip = physics.slipAmount;
    if (slip <= Tuning.skidSlipThreshold) {
      _wasSkidding = false;
      _puffBudget = 0;
      return;
    }

    final c = cos(physics.angle);
    final s = sin(physics.angle);
    // Local (x, ±y) rotated by heading, plus car position.
    final lx = carPos.x + _rearX * c - (-_sideY) * s;
    final ly = carPos.y + _rearX * s + (-_sideY) * c;
    final rx = carPos.x + _rearX * c - _sideY * s;
    final ry = carPos.y + _rearX * s + _sideY * c;

    // Normalised 0..1 intensity above the threshold.
    final intensity =
        ((slip - Tuning.skidSlipThreshold) / (1 - Tuning.skidSlipThreshold))
            .clamp(0.0, 1.0);

    if (leavesSkids) {
      if (!_wasSkidding) {
        _prevL.setValues(lx, ly);
        _prevR.setValues(rx, ry);
      } else {
        final dx = lx - _prevL.x;
        final dy = ly - _prevL.y;
        if (dx * dx + dy * dy >=
            Tuning.skidMinSegmentLength * Tuning.skidMinSegmentLength) {
          final alpha = Tuning.skidMaxAlpha * (0.4 + 0.6 * intensity);
          skids
            ..addSegment(_prevL.x, _prevL.y, lx, ly, alpha)
            ..addSegment(_prevR.x, _prevR.y, rx, ry, alpha);
          _prevL.setValues(lx, ly);
          _prevR.setValues(rx, ry);
        }
      }
    }
    _wasSkidding = true;

    _puffBudget += Tuning.smokeRate * intensity * dt;
    final vx = physics.velocity.x;
    final vy = physics.velocity.y;
    while (_puffBudget >= 1) {
      _puffBudget -= 1;
      smoke
        ..puff(lx, ly, vx, vy, intensity)
        ..puff(rx, ry, vx, vy, intensity);
    }
  }
}
