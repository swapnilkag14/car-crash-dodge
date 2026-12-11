import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../config/tuning.dart';
import '../crash_game.dart';
import '../effects/alpha_paints.dart';

/// Draws an arrow at the screen edge for every live enemy that is off-screen,
/// pointing toward it. Closer enemies get bigger, more opaque arrows.
/// Lives in the viewport (screen space); one component draws all arrows.
class OffscreenIndicators extends Component with HasGameReference<CrashGame> {
  OffscreenIndicators() : super(priority: -10);

  final AlphaPaints _paints = AlphaPaints(Palette.indicator, levels: 16);
  final Paint _warningPaint = Paint()..color = Palette.policeWarning;

  /// Triangle pointing along +x, tip at the origin.
  final Path _arrow = Path()
    ..moveTo(0, 0)
    ..lineTo(-Tuning.indicatorSize * 1.4, -Tuning.indicatorSize * 0.8)
    ..lineTo(-Tuning.indicatorSize * 1.4, Tuning.indicatorSize * 0.8)
    ..close();

  @override
  void render(Canvas canvas) {
    final cam = game.camera;
    final view = cam.visibleWorldRect;
    final vf = cam.viewfinder;
    final zoom = vf.zoom;
    final size = cam.viewport.virtualSize;
    final cx = size.x / 2;
    final cy = size.y / 2;
    final halfW = cx - Tuning.indicatorMargin;
    final halfH = cy - Tuning.indicatorMargin;

    for (final e in game.spawner.active) {
      if (!e.alive) continue;
      final ex = e.position.x;
      final ey = e.position.y;
      if (view.contains(Offset(ex, ey))) continue;

      // Screen-space direction from the screen centre.
      final dx = (ex - vf.position.x) * zoom;
      final dy = (ey - vf.position.y) * zoom;
      if (dx == 0 && dy == 0) continue;
      final t = min(
        dx.abs() > 0 ? halfW / dx.abs() : double.infinity,
        dy.abs() > 0 ? halfH / dy.abs() : double.infinity,
      );
      final px = cx + dx * t;
      final py = cy + dy * t;

      // How far beyond the edge the enemy is, in world units.
      final beyond = sqrt(dx * dx + dy * dy) * (1 - t) / zoom;
      final near = (1 - beyond / Tuning.indicatorFarDistance).clamp(0.0, 1.0);
      final alpha =
          Tuning.indicatorMinAlpha + (1 - Tuning.indicatorMinAlpha) * near;
      final scale =
          Tuning.indicatorMinScale + (1 - Tuning.indicatorMinScale) * near;

      canvas
        ..save()
        ..translate(px, py)
        ..rotate(atan2(dy, dx))
        ..scale(scale)
        ..drawPath(_arrow, _paints.forAlpha(alpha))
        ..restore();
    }

    // Police siren warnings: big flashing arrows where a car will appear.
    for (final w in game.spawner.warnings) {
      if (!w.active) continue;
      if ((w.timeLeft / Tuning.warningFlashInterval).floor().isOdd) continue;
      final dx = cos(w.angle);
      final dy = sin(w.angle);
      final t = min(
        dx.abs() > 0 ? halfW / dx.abs() : double.infinity,
        dy.abs() > 0 ? halfH / dy.abs() : double.infinity,
      );
      canvas
        ..save()
        ..translate(cx + dx * t, cy + dy * t)
        ..rotate(w.angle)
        ..scale(Tuning.warningArrowScale)
        ..drawPath(_arrow, _warningPaint)
        ..restore();
    }
  }
}
