import 'dart:math';
import 'dart:ui';

import 'art_palette.dart';

/// Seamless ground tiles (size × size). Every scattered detail is drawn at
/// all 9 wrap offsets so it continues across tile edges.

void _wrapped(double size, void Function(Offset shift) draw) {
  for (final dx in [-size, 0.0, size]) {
    for (final dy in [-size, 0.0, size]) {
      draw(Offset(dx, dy));
    }
  }
}

void drawDesert(Canvas c, double size) {
  final rng = Random(11);
  c.drawRect(Rect.fromLTWH(0, 0, size, size), fill(const Color(0xFFEBC98F)));

  // Dune ripples: wavy bands whose period divides the tile, so they wrap.
  for (var row = 0; row < 8; row++) {
    // Drawn one tile above and below too, so ripples crossing the top/bottom
    // edge continue on the other side. Butt caps keep the left/right ends clean.
    for (final dy in [-size, 0.0, size]) {
      final y0 = row * size / 8 + dy;
      final p = Path()..moveTo(-4, y0 + sin(-4 / size * 2 * pi * 2 + row) * 5);
      for (var x = 0.0; x <= size + 4; x += 4) {
        p.lineTo(x, y0 + sin(x / size * 2 * pi * 2 + row) * 5);
      }
      c.drawPath(
        p,
        stroke(const Color(0x1F8A6A3D), 3)..strokeCap = StrokeCap.butt,
      );
      final p2 = Path()
        ..moveTo(-4, y0 + 6 + sin(-4 / size * 2 * pi * 2 + row) * 5);
      for (var x = 0.0; x <= size + 4; x += 4) {
        p2.lineTo(x, y0 + 6 + sin(x / size * 2 * pi * 2 + row) * 5);
      }
      c.drawPath(
        p2,
        stroke(const Color(0x33FFF4E0), 2)..strokeCap = StrokeCap.butt,
      );
    }
  }

  // Pebbles and darker sand patches.
  for (var i = 0; i < 26; i++) {
    final o = Offset(rng.nextDouble() * size, rng.nextDouble() * size);
    final w = 2 + rng.nextDouble() * 4;
    final h = w * (0.6 + rng.nextDouble() * 0.4);
    _wrapped(size, (s) {
      c.drawOval(
        Rect.fromCenter(
          center: o + s + const Offset(0.6, 0.8),
          width: w,
          height: h,
        ),
        fill(const Color(0x33000000)),
      );
      c.drawOval(
        Rect.fromCenter(center: o + s, width: w, height: h),
        fill(const Color(0xFFC9A26B)),
      );
    });
  }
  for (var i = 0; i < 6; i++) {
    final o = Offset(rng.nextDouble() * size, rng.nextDouble() * size);
    final rad = 16 + rng.nextDouble() * 22;
    _wrapped(
      size,
      (s) => c.drawCircle(o + s, rad, fill(const Color(0x14A0763F))),
    );
  }
  // Dry cracks.
  for (var i = 0; i < 4; i++) {
    var o = Offset(rng.nextDouble() * size, rng.nextDouble() * size);
    final pts = <Offset>[o];
    for (var k = 0; k < 4; k++) {
      o += Offset(rng.nextDouble() * 14 - 7, rng.nextDouble() * 14 - 7);
      pts.add(o);
    }
    _wrapped(size, (s) {
      final p = Path()..moveTo(pts.first.dx + s.dx, pts.first.dy + s.dy);
      for (final q in pts.skip(1)) {
        p.lineTo(q.dx + s.dx, q.dy + s.dy);
      }
      c.drawPath(p, stroke(const Color(0x40805E33), 1));
    });
  }
}

void drawCity(Canvas c, double size) {
  final rng = Random(23);
  c.drawRect(Rect.fromLTWH(0, 0, size, size), fill(const Color(0xFF4A4E69)));

  // Asphalt grain.
  for (var i = 0; i < 420; i++) {
    final o = Offset(rng.nextDouble() * size, rng.nextDouble() * size);
    final light = rng.nextBool();
    final rad = 0.6 + rng.nextDouble() * 0.7;
    _wrapped(
      size,
      (s) => c.drawCircle(
        o + s,
        rad,
        fill(light ? const Color(0x22FFFFFF) : const Color(0x26000000)),
      ),
    );
  }
  // Tar patches.
  for (var i = 0; i < 4; i++) {
    final o = Offset(rng.nextDouble() * size, rng.nextDouble() * size);
    final w = 30 + rng.nextDouble() * 40;
    final h = 14 + rng.nextDouble() * 20;
    _wrapped(
      size,
      (s) => c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: o + s, width: w, height: h),
          const Radius.circular(6),
        ),
        fill(const Color(0x223A3D55)),
      ),
    );
  }

  // Lane markings on the tile edges: a dashed grid across the plaza.
  final dash = fill(const Color(0x99FFF4E0));
  for (var t = 0.0; t < size; t += 32) {
    for (final edge in [0.0, size]) {
      c.drawRRect(rr(t + 4, edge - 1.5, t + 22, edge + 1.5, 1.5), dash);
      c.drawRRect(rr(edge - 1.5, t + 4, edge + 1.5, t + 22, 1.5), dash);
    }
  }
  // Parking bays along the middle.
  final bay = stroke(const Color(0x55FFF4E0), 2);
  for (var x = 24.0; x < size - 24; x += 52) {
    c.drawLine(Offset(x, size * 0.5 - 26), Offset(x, size * 0.5 + 26), bay);
  }
  c.drawLine(Offset(24, size * 0.5), Offset(size - 24, size * 0.5), bay);

  // Manhole cover.
  final m = Offset(size * 0.78, size * 0.22);
  c.drawCircle(m, 11, fill(const Color(0xFF3A3D55)));
  c.drawCircle(m, 11, stroke(const Color(0x55FFFFFF), 1.2));
  for (var k = -2; k <= 2; k++) {
    c.drawLine(
      m + Offset(-7, k * 3.2),
      m + Offset(7, k * 3.2),
      stroke(const Color(0x33FFFFFF), 1),
    );
  }
}

void drawSnow(Canvas c, double size) {
  final rng = Random(37);
  c.drawRect(Rect.fromLTWH(0, 0, size, size), fill(const Color(0xFFEEF4FA)));

  // Soft drifts (shadows) and ice patches.
  for (var i = 0; i < 9; i++) {
    final o = Offset(rng.nextDouble() * size, rng.nextDouble() * size);
    final w = 40 + rng.nextDouble() * 60;
    final h = 16 + rng.nextDouble() * 22;
    _wrapped(
      size,
      (s) => c.drawOval(
        Rect.fromCenter(center: o + s, width: w, height: h),
        fill(const Color(0x33B8CBE0)),
      ),
    );
  }
  for (var i = 0; i < 3; i++) {
    final o = Offset(rng.nextDouble() * size, rng.nextDouble() * size);
    final w = 50 + rng.nextDouble() * 40;
    final h = 26 + rng.nextDouble() * 16;
    _wrapped(size, (s) {
      c.drawOval(
        Rect.fromCenter(center: o + s, width: w, height: h),
        fill(const Color(0x66CFE3F5)),
      );
      c.drawLine(
        o + s + Offset(-w * 0.25, -2),
        o + s + Offset(w * 0.05, -h * 0.25),
        stroke(const Color(0xAAFFFFFF), 1.5),
      );
    });
  }
  // Sparkles.
  for (var i = 0; i < 70; i++) {
    final o = Offset(rng.nextDouble() * size, rng.nextDouble() * size);
    final big = rng.nextDouble() < 0.15;
    _wrapped(
      size,
      (s) => c.drawCircle(
        o + s,
        big ? 1.3 : 0.7,
        fill(big ? const Color(0xFFFFFFFF) : const Color(0x998FA8C4)),
      ),
    );
  }
}
