import 'dart:math';
import 'dart:ui';

import 'art_palette.dart';

/// Obstacles and pickups, drawn top-down inside a (2r × 2r) box at the origin.

void drawRock(Canvas c, double r) {
  final center = Offset(r, r);
  Path poly(double scale, Offset shift) {
    const pts = [1.0, 0.82, 0.95, 0.78, 1.0, 0.86, 0.92, 0.8];
    final p = Path();
    for (var i = 0; i < pts.length; i++) {
      final a = i / pts.length * 2 * pi + 0.2;
      final pt = center + shift + Offset(cos(a), sin(a)) * (r * pts[i] * scale);
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  c.drawPath(poly(0.98, const Offset(2, 2.5)), fill(Art.shadow));
  c.drawPath(poly(0.98, Offset.zero), fill(Art.shade(Art.rock, 0.18)));
  c.drawPath(poly(0.8, const Offset(-1.5, -1.8)), fill(Art.rock));
  c.drawPath(
    poly(0.42, Offset(-r * 0.22, -r * 0.25)),
    fill(Art.shade(Art.rock, -0.25)),
  );
  // Cracks.
  final crack = stroke(Art.shade(Art.rock, 0.3), 1);
  c.drawLine(
    center + Offset(r * 0.1, -r * 0.1),
    center + Offset(r * 0.45, r * 0.2),
    crack,
  );
  c.drawLine(
    center + Offset(-r * 0.3, r * 0.25),
    center + Offset(-r * 0.05, r * 0.5),
    crack,
  );
}

void drawBarrel(Canvas c, double r) {
  final o = Offset(r, r);
  c.drawCircle(o + const Offset(1.6, 2), r * 0.96, fill(Art.shadow));
  c.drawCircle(o, r * 0.96, fill(Art.shade(Art.barrel, 0.22)));
  c.drawCircle(o, r * 0.82, fill(Art.barrel));
  c.drawCircle(o, r * 0.82, stroke(Art.shade(Art.barrel, 0.3), 1.2));
  // Hazard ring + lid.
  c.drawCircle(o, r * 0.6, stroke(Art.hazard, 2.2));
  c.drawCircle(o, r * 0.38, fill(Art.shade(Art.barrel, -0.15)));
  c.drawCircle(o + Offset(r * 0.18, -r * 0.12), r * 0.12, fill(Art.ink));
  c.drawCircle(
    o + Offset(-r * 0.4, -r * 0.45),
    r * 0.18,
    fill(Art.withAlpha(Art.white, 0.35)),
  );
}

void drawCone(Canvas c, double r) {
  final o = Offset(r, r);
  c.drawRRect(
    rr(0.5, 0.5, r * 2 - 0.5, r * 2 - 0.5, 3).shift(const Offset(1.2, 1.5)),
    fill(Art.shadow),
  );
  c.drawRRect(
    rr(0.5, 0.5, r * 2 - 0.5, r * 2 - 0.5, 3),
    fill(Art.shade(Art.cone, 0.25)),
  );
  c.drawCircle(o, r * 0.74, fill(Art.cone));
  c.drawCircle(o, r * 0.48, stroke(Art.white, 2));
  c.drawCircle(o, r * 0.2, fill(Art.shade(Art.cone, -0.3)));
}

void drawOil(Canvas c, double r) {
  final blobs = [
    (Offset(r * 0.95, r * 1.05), r * 0.7),
    (Offset(r * 0.55, r * 0.8), r * 0.42),
    (Offset(r * 1.45, r * 0.75), r * 0.38),
    (Offset(r * 1.35, r * 1.4), r * 0.45),
    (Offset(r * 0.6, r * 1.45), r * 0.3),
  ];
  // One path, so overlapping blobs don't stack into darker spots.
  final puddle = Path();
  for (final (o, rad) in blobs) {
    puddle.addOval(Rect.fromCircle(center: o, radius: rad));
  }
  c.drawPath(puddle, fill(Art.oil));
  // Rainbow sheen.
  c.drawArc(
    Rect.fromCircle(center: Offset(r * 0.9, r), radius: r * 0.4),
    3.6,
    1.6,
    false,
    stroke(Art.withAlpha(Art.lilac, 0.45), 2.5),
  );
  c.drawArc(
    Rect.fromCircle(center: Offset(r * 0.9, r), radius: r * 0.3),
    3.8,
    1.3,
    false,
    stroke(Art.withAlpha(Art.teal, 0.4), 2),
  );
  c.drawCircle(
    Offset(r * 1.35, r * 1.3),
    r * 0.1,
    fill(Art.withAlpha(Art.white, 0.25)),
  );
}

// ---------------------------------------------------------------- pickups

void _token(Canvas c, double r, Color color) {
  final o = Offset(r, r);
  c.drawCircle(o + const Offset(1, 1.4), r * 0.92, fill(Art.shadow));
  c.drawCircle(o, r * 0.92, fill(Art.white));
  c.drawCircle(o, r * 0.78, fill(color));
  c.drawCircle(
    o + Offset(-r * 0.3, -r * 0.35),
    r * 0.2,
    fill(Art.withAlpha(Art.white, 0.35)),
  );
}

void drawCoin(Canvas c, double r) {
  final o = Offset(r, r);
  c.drawCircle(o + const Offset(1, 1.4), r * 0.7, fill(Art.shadow));
  c.drawCircle(o, r * 0.7, fill(Art.shade(Art.coin, 0.18)));
  c.drawCircle(o, r * 0.56, fill(Art.coin));
  _star(c, o, r * 0.34, Art.shade(Art.coin, 0.22));
  c.drawCircle(
    o + Offset(-r * 0.25, -r * 0.3),
    r * 0.12,
    fill(Art.withAlpha(Art.white, 0.6)),
  );
}

void drawShieldPickup(Canvas c, double r) {
  _token(c, r, Art.shield);
  final o = Offset(r, r);
  final s = r * 0.5;
  final p = Path()
    ..moveTo(o.dx, o.dy - s)
    ..lineTo(o.dx + s * 0.85, o.dy - s * 0.65)
    ..quadraticBezierTo(o.dx + s * 0.8, o.dy + s * 0.55, o.dx, o.dy + s)
    ..quadraticBezierTo(
      o.dx - s * 0.8,
      o.dy + s * 0.55,
      o.dx - s * 0.85,
      o.dy - s * 0.65,
    )
    ..close();
  c.drawPath(p, fill(Art.cream));
}

void drawRepairPickup(Canvas c, double r) {
  _token(c, r, Art.repair);
  final o = Offset(r, r);
  final a = r * 0.46;
  final b = r * 0.15;
  c.drawRRect(rr(o.dx - a, o.dy - b, o.dx + a, o.dy + b, 1.5), fill(Art.cream));
  c.drawRRect(rr(o.dx - b, o.dy - a, o.dx + b, o.dy + a, 1.5), fill(Art.cream));
}

void drawNitroPickup(Canvas c, double r) {
  _token(c, r, Art.nitro);
  final o = Offset(r, r);
  final s = r * 0.55;
  final p = Path()
    ..moveTo(o.dx + s * 0.2, o.dy - s)
    ..lineTo(o.dx - s * 0.5, o.dy + s * 0.12)
    ..lineTo(o.dx - s * 0.02, o.dy + s * 0.12)
    ..lineTo(o.dx - s * 0.25, o.dy + s)
    ..lineTo(o.dx + s * 0.5, o.dy - s * 0.15)
    ..lineTo(o.dx + s * 0.02, o.dy - s * 0.15)
    ..close();
  c.drawPath(p, fill(Art.cream));
}

void drawMagnetPickup(Canvas c, double r) {
  _token(c, r, Art.magnet);
  final o = Offset(r, r);
  final s = r * 0.42;
  final arc = Path()
    ..addArc(Rect.fromCircle(center: o + Offset(0, s * 0.1), radius: s), 0, pi);
  c.drawPath(arc, stroke(Art.cream, r * 0.22)..strokeCap = StrokeCap.butt);
  // Legs with silver tips.
  for (final dx in [-s, s]) {
    c.drawLine(
      o + Offset(dx, s * 0.1),
      o + Offset(dx, -s * 0.55),
      stroke(Art.cream, r * 0.22)..strokeCap = StrokeCap.butt,
    );
    c.drawLine(
      o + Offset(dx, -s * 0.55),
      o + Offset(dx, -s * 0.95),
      stroke(Art.steel, r * 0.22)..strokeCap = StrokeCap.butt,
    );
  }
}

void _star(Canvas c, Offset o, double r, Color color) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final a = -pi / 2 + i * pi / 5;
    final rr = i.isEven ? r : r * 0.45;
    final pt = o + Offset(cos(a) * rr, sin(a) * rr);
    i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
  }
  c.drawPath(p..close(), fill(color));
}
