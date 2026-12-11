import 'dart:math';
import 'dart:ui';

import 'art_palette.dart';

/// Body styles. All are strictly top-down, nose pointing right (+x).
enum Style { compact, sedan, sports, muscle, van, police, truck, rammer, bomb }

class CarLook {
  const CarLook({
    required this.style,
    required this.body,
    this.accent,
    this.roof,
  });

  final Style style;
  final Color body;
  final Color? accent;
  final Color? roof;
}

/// Cabin layout per style: roof start/end as a fraction of length, side inset
/// as a fraction of width, and body corner radii (rear, front).
class _Shape {
  const _Shape(this.roofStart, this.roofEnd, this.inset, this.rear, this.front);
  final double roofStart, roofEnd, inset, rear, front;
}

const _shapes = {
  Style.compact: _Shape(0.26, 0.62, 0.17, 7, 9),
  Style.sedan: _Shape(0.28, 0.60, 0.17, 5, 7),
  Style.sports: _Shape(0.30, 0.54, 0.19, 5, 10),
  Style.muscle: _Shape(0.24, 0.52, 0.16, 4, 6),
  Style.van: _Shape(0.08, 0.80, 0.12, 4, 6),
  Style.police: _Shape(0.28, 0.60, 0.17, 5, 7),
  Style.rammer: _Shape(0.22, 0.52, 0.17, 5, 4),
  Style.bomb: _Shape(0.24, 0.66, 0.15, 9, 9),
};

/// Draws a car of [len] × [wid] at the origin. [damage] 0 clean, 1 dented,
/// 2 smoking (cracked glass, scorch), 3 destroyed husk. [frame] picks light
/// states for police (siren side) and bomb (fuse spark).
void drawCar(
  Canvas c,
  double len,
  double wid,
  CarLook look, {
  int damage = 0,
  int frame = 0,
  int seed = 1,
}) {
  if (look.style == Style.truck) {
    _drawTruck(c, len, wid, look, damage);
    return;
  }
  final s = _shapes[look.style]!;
  final rng = Random(seed);
  final bodyColor = look.body;
  final dark = Art.shade(bodyColor, 0.28);
  final light = Art.shade(bodyColor, -0.18);
  final roofColor = look.roof ?? Art.shade(bodyColor, 0.12);

  // Everything goes in one layer so damage chips can be cut out with
  // BlendMode.clear and the husk tint only covers car pixels.
  c.saveLayer(Rect.fromLTWH(-6, -6, len + 12, wid + 12), Paint());

  final bodyRect = carRR(1, wid * 0.07, len - 1, wid * 0.93, s.rear, s.front);

  // Drop shadow.
  c.drawRRect(bodyRect.shift(const Offset(1.4, 1.8)), fill(Art.shadow));

  // Wheels peek out at the corners.
  final wl = len * 0.19;
  final ww = wid * 0.2;
  for (final x in [len * 0.12, len * 0.68]) {
    for (final y in [0.0, wid - ww]) {
      c.drawRRect(rr(x, y, x + wl, y + ww, 2), fill(Art.tyre));
    }
  }

  // Body with a soft bevel.
  c.drawRRect(bodyRect, fill(bodyColor));
  c.drawRRect(bodyRect.deflate(2.2), fill(light));
  c.drawRRect(bodyRect.deflate(3.4), fill(bodyColor));

  // Style accents under the cabin.
  _accents(c, len, wid, look, s);

  // Cabin: rear window, roof, windshield.
  final top = wid * s.inset;
  final bot = wid * (1 - s.inset);
  final rs = len * s.roofStart;
  final re = len * s.roofEnd;
  final glassColor = damage >= 3 ? Art.ink : Art.glass;
  final rearWin = Path()
    ..moveTo(rs - len * 0.08, top + wid * 0.07)
    ..lineTo(rs, top)
    ..lineTo(rs, bot)
    ..lineTo(rs - len * 0.08, bot - wid * 0.07)
    ..close();
  final windshield = Path()
    ..moveTo(re, top)
    ..lineTo(re + len * 0.12, top + wid * 0.06)
    ..lineTo(re + len * 0.12, bot - wid * 0.06)
    ..lineTo(re, bot)
    ..close();
  if (look.style != Style.van) c.drawPath(rearWin, fill(glassColor));
  c.drawPath(windshield, fill(glassColor));
  c.drawRRect(rr(rs, top, re, bot, 3), fill(roofColor));
  if (damage < 3) {
    c.drawLine(
      Offset(re + len * 0.03, top + wid * 0.12),
      Offset(re + len * 0.09, top + wid * 0.2),
      stroke(Art.glassShine, 1.2),
    );
  }

  _roofExtras(c, len, wid, look, s, frame, damage);

  // Lights.
  final headA = Offset(len - 3, wid * 0.24);
  final headB = Offset(len - 3, wid * 0.76);
  c.drawOval(
    Rect.fromCenter(center: headA, width: 3, height: 4.5),
    fill(damage >= 1 ? Art.ink : Art.headlight),
  );
  c.drawOval(
    Rect.fromCenter(center: headB, width: 3, height: 4.5),
    fill(damage >= 3 ? Art.ink : Art.headlight),
  );
  for (final y in [wid * 0.2, wid * 0.8 - 3]) {
    c.drawRRect(rr(1.6, y, 3.6, y + 3, 1), fill(Art.taillight));
  }

  // Outline gives the flat "sticker" look.
  c.drawRRect(bodyRect, stroke(dark, 1));

  _damage(c, len, wid, damage, bodyColor, rng, top, bot, re);
  c.restore();
}

void _accents(Canvas c, double len, double wid, CarLook look, _Shape s) {
  final a = look.accent;
  switch (look.style) {
    case Style.sports:
      // Twin racing stripes over hood and trunk.
      if (a == null) return;
      for (final y in [wid * 0.38, wid * 0.56]) {
        c.drawRect(Rect.fromLTWH(3, y, len - 6, wid * 0.07), fill(a));
      }
      // Rear spoiler.
      c.drawRRect(rr(1.5, wid * 0.1, 4.5, wid * 0.9, 1.2), fill(Art.ink));
    case Style.muscle:
      if (a == null) return;
      c.drawRect(Rect.fromLTWH(3, wid * 0.42, len - 6, wid * 0.16), fill(a));
      // Hood scoop.
      c.drawRRect(
        rr(len * 0.7, wid * 0.36, len * 0.84, wid * 0.64, 2),
        fill(Art.shade(look.body, 0.35)),
      );
    case Style.compact:
      if (a == null) return;
      // Cheerful roof-edge dots.
      for (final x in [len * 0.8, len * 0.86]) {
        c.drawCircle(Offset(x, wid * 0.5), 1.6, fill(a));
      }
    case Style.police:
      // Navy hood and trunk, white middle.
      c.drawRRect(
        carRR(1, wid * 0.07, len * 0.24, wid * 0.93, s.rear, 0),
        fill(Art.policeNavy),
      );
      c.drawRRect(
        carRR(len * 0.7, wid * 0.07, len - 1, wid * 0.93, 0, s.front),
        fill(Art.policeNavy),
      );
    case Style.rammer:
      // Steel ram plate with spikes at the nose.
      c.drawRRect(rr(len - 6, -0.5, len + 0.5, wid + 0.5, 2), fill(Art.steel));
      for (var i = 0; i < 4; i++) {
        final y = wid * (0.15 + i * 0.233);
        c.drawPath(
          Path()
            ..moveTo(len, y - 2.5)
            ..lineTo(len + 3.5, y)
            ..lineTo(len, y + 2.5)
            ..close(),
          fill(Art.shade(Art.steel, 0.25)),
        );
      }
      if (a != null) {
        c.drawRect(Rect.fromLTWH(3, wid * 0.46, len - 10, wid * 0.08), fill(a));
      }
    case Style.van:
      if (a == null) return;
      c.drawRect(Rect.fromLTWH(3, wid * 0.08, len - 6, 2.2), fill(a));
      c.drawRect(Rect.fromLTWH(3, wid * 0.92 - 2.2, len - 6, 2.2), fill(a));
    case Style.sedan:
    case Style.bomb:
    case Style.truck:
      break;
  }
}

void _roofExtras(
  Canvas c,
  double len,
  double wid,
  CarLook look,
  _Shape s,
  int frame,
  int damage,
) {
  final rs = len * s.roofStart;
  final re = len * s.roofEnd;
  switch (look.style) {
    case Style.police:
      // Light bar across the roof; [frame] picks which side is lit.
      final x = (rs + re) / 2 - 2.5;
      final redLit = frame == 0;
      c.drawRRect(rr(x, wid * 0.2, x + 5, wid * 0.8, 1.5), fill(Art.ink));
      final red = redLit ? Art.sirenRed : Art.shade(Art.sirenRed, 0.5);
      final blue = redLit ? Art.shade(Art.sirenBlue, 0.5) : Art.sirenBlue;
      c.drawRRect(rr(x + 0.8, wid * 0.22, x + 4.2, wid * 0.49, 1), fill(red));
      c.drawRRect(rr(x + 0.8, wid * 0.51, x + 4.2, wid * 0.78, 1), fill(blue));
      final glowAt = Offset(x + 2.5, redLit ? wid * 0.35 : wid * 0.65);
      c.drawCircle(
        glowAt,
        7,
        fill(Art.withAlpha(redLit ? Art.sirenRed : Art.sirenBlue, 0.28)),
      );
    case Style.van:
      // Roof rack.
      for (var i = 0; i < 3; i++) {
        final x = rs + (re - rs) * (0.25 + i * 0.25);
        c.drawLine(
          Offset(x, wid * 0.2),
          Offset(x, wid * 0.8),
          stroke(Art.shade(look.body, 0.3), 1.2),
        );
      }
    case Style.bomb:
      // A cartoon bomb strapped to the roof.
      final center = Offset((rs + re) / 2, wid / 2);
      final r = wid * 0.27;
      c.drawCircle(center + const Offset(1, 1.2), r, fill(Art.shadow));
      c.drawCircle(center, r, fill(Art.ink));
      c.drawCircle(
        center + Offset(-r * 0.35, -r * 0.35),
        r * 0.28,
        fill(Art.withAlpha(Art.white, 0.35)),
      );
      final fuseEnd = center + Offset(r * 0.9, -r * 1.05);
      c.drawLine(
        center + Offset(r * 0.5, -r * 0.6),
        fuseEnd,
        stroke(Art.cream, 1.3),
      );
      if (frame == 1 && damage < 3) {
        c.drawCircle(fuseEnd, 3.4, fill(Art.withAlpha(Art.ember, 0.5)));
        _star(c, fuseEnd, 2.6, Art.hazard);
      }
    case Style.compact:
    case Style.sedan:
    case Style.sports:
    case Style.muscle:
    case Style.rammer:
    case Style.truck:
      break;
  }
}

void _damage(
  Canvas c,
  double len,
  double wid,
  int damage,
  Color body,
  Random rng,
  double top,
  double bot,
  double re,
) {
  if (damage == 0) return;
  final dent = fill(Art.withAlpha(Art.shade(body, 0.3), 0.75));
  final scratch = stroke(Art.withAlpha(Art.shade(body, -0.45), 0.9), 0.8);
  final dents = damage == 1 ? 3 : 6;
  for (var i = 0; i < dents; i++) {
    final x = 4 + rng.nextDouble() * (len - 8);
    final y = 3 + rng.nextDouble() * (wid - 6);
    c.drawOval(
      Rect.fromCenter(
        center: Offset(x, y),
        width: 3 + rng.nextDouble() * 4,
        height: 2 + rng.nextDouble() * 3,
      ),
      dent,
    );
  }
  for (var i = 0; i < damage + 1; i++) {
    final x = 4 + rng.nextDouble() * (len - 12);
    final y = 3 + rng.nextDouble() * (wid - 6);
    c.drawLine(
      Offset(x, y),
      Offset(x + 4 + rng.nextDouble() * 5, y + 1.5),
      scratch,
    );
  }

  if (damage >= 2) {
    // Cracked windshield.
    final crack = stroke(Art.withAlpha(Art.white, 0.85), 0.6);
    final o = Offset(re + len * 0.06, (top + bot) / 2);
    for (var i = 0; i < 5; i++) {
      final a = i * 1.25 + rng.nextDouble() * 0.5;
      c.drawLine(o, o + Offset(cos(a) * 4, sin(a) * 4.5), crack);
    }
    // Scorch on the bonnet.
    final scorch = fill(Art.withAlpha(Art.ink, 0.45));
    for (var i = 0; i < 3; i++) {
      c.drawCircle(
        Offset(
          len * (0.72 + rng.nextDouble() * 0.18),
          wid * (0.3 + rng.nextDouble() * 0.4),
        ),
        1.8 + rng.nextDouble() * 2.2,
        scorch,
      );
    }
    // Chipped corners (cut out of the layer).
    final clear = Paint()..blendMode = BlendMode.clear;
    c.drawCircle(Offset(len - 0.5, wid * 0.1), 2.6, clear);
    c.drawCircle(Offset(1.2, wid * 0.88), 2.2, clear);
  }

  if (damage >= 3) {
    // Charred husk: tint only existing pixels.
    c.drawRect(
      Rect.fromLTWH(-6, -6, len + 12, wid + 12),
      Paint()
        ..color = Art.withAlpha(Art.ink, 0.72)
        ..blendMode = BlendMode.srcATop,
    );
    for (var i = 0; i < 7; i++) {
      c.drawCircle(
        Offset(
          3 + rng.nextDouble() * (len - 6),
          3 + rng.nextDouble() * (wid - 6),
        ),
        0.8 + rng.nextDouble() * 1.2,
        fill(Art.withAlpha(Art.ember, 0.9)),
      );
    }
    final clear = Paint()..blendMode = BlendMode.clear;
    c.drawCircle(Offset(len * 0.45, -0.5), 2.8, clear);
    c.drawCircle(Offset(len * 0.8, wid + 0.5), 3, clear);
  }
}

void _drawTruck(Canvas c, double len, double wid, CarLook look, int damage) {
  c.saveLayer(Rect.fromLTWH(-6, -6, len + 12, wid + 12), Paint());
  final cabStart = len * 0.68;
  final box = rr(1, wid * 0.04, cabStart - 1.5, wid * 0.96, 3);
  final cab = carRR(cabStart, wid * 0.1, len - 1, wid * 0.9, 3, 6);

  c.drawRRect(box.shift(const Offset(1.6, 2)), fill(Art.shadow));
  c.drawRRect(cab.shift(const Offset(1.6, 2)), fill(Art.shadow));

  // Six wheels.
  final wl = len * 0.13;
  final ww = wid * 0.16;
  for (final x in [len * 0.06, len * 0.22, len * 0.74]) {
    for (final y in [-0.5, wid - ww + 0.5]) {
      c.drawRRect(rr(x, y, x + wl, y + ww, 2), fill(Art.tyre));
    }
  }

  // Cargo box with ribs.
  final boxColor = look.accent ?? Art.truckBox;
  c.drawRRect(box, fill(boxColor));
  final rib = stroke(Art.shade(boxColor, 0.15), 1.2);
  for (var i = 1; i < 6; i++) {
    final x = 1 + (cabStart - 2.5) * i / 6;
    c.drawLine(Offset(x, wid * 0.1), Offset(x, wid * 0.9), rib);
  }
  c.drawRRect(box, stroke(Art.shade(boxColor, 0.3), 1));

  // Cab.
  c.drawRRect(cab, fill(look.body));
  c.drawRRect(
    rr(cabStart + 2, wid * 0.22, len * 0.84, wid * 0.78, 2),
    fill(Art.shade(look.body, 0.12)),
  );
  c.drawPath(
    Path()
      ..moveTo(len * 0.84, wid * 0.2)
      ..lineTo(len * 0.93, wid * 0.25)
      ..lineTo(len * 0.93, wid * 0.75)
      ..lineTo(len * 0.84, wid * 0.8)
      ..close(),
    fill(damage >= 3 ? Art.ink : Art.glass),
  );
  for (final y in [wid * 0.24, wid * 0.76]) {
    c.drawOval(
      Rect.fromCenter(center: Offset(len - 2.6, y), width: 3, height: 4),
      fill(Art.headlight),
    );
  }
  c.drawRRect(cab, stroke(Art.shade(look.body, 0.3), 1));
  c.restore();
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
