import 'dart:ui';

/// The soft flat palette all sprites are drawn from. Warm, bright colours are
/// for the player and pickups; enemies use duller or darker tones so they
/// read as "the others" on every arena.
class Art {
  Art._();

  // Neutrals
  static const ink = Color(0xFF2B2D42);
  static const cream = Color(0xFFFFF4E0);
  static const white = Color(0xFFFAFBFD);
  static const slate = Color(0xFF8D99AE);
  static const glass = Color(0xFF3A4A6B);
  static const glassShine = Color(0x66FFFFFF);
  static const tyre = Color(0xFF26283A);
  static const shadow = Color(0x38000000);

  // Player cars
  static const sunflower = Color(0xFFFFC857);
  static const teal = Color(0xFF4ECDC4);
  static const coral = Color(0xFFFF6B6B);
  static const lilac = Color(0xFFA29BFE);

  // Enemies
  static const chaser = Color(0xFF6D7A99);
  static const policeNavy = Color(0xFF2E3A5C);
  static const truck = Color(0xFFC08552);
  static const truckBox = Color(0xFFE3C9A8);
  static const rammer = Color(0xFFD16BA5);
  static const steel = Color(0xFFB8C0CC);
  static const bomb = Color(0xFF3D405B);

  // Lights
  static const headlight = Color(0xFFFFF1B8);
  static const taillight = Color(0xFFE63946);
  static const sirenRed = Color(0xFFFF4D5E);
  static const sirenBlue = Color(0xFF4DA3FF);
  static const ember = Color(0xFFFF9F45);

  // Props
  static const rock = Color(0xFFA3A9B7);
  static const barrel = Color(0xFFE4572E);
  static const hazard = Color(0xFFFFC857);
  static const cone = Color(0xFFFF8C42);
  static const oil = Color(0xCC23252F);

  // Pickups
  static const coin = Color(0xFFFFC857);
  static const shield = Color(0xFF5DADE2);
  static const repair = Color(0xFF7BD389);
  static const nitro = Color(0xFFA29BFE);
  static const magnet = Color(0xFFFF6B6B);

  /// Mixes [c] toward black (amount > 0) or white (amount < 0).
  static Color shade(Color c, double amount) {
    final t = amount.abs().clamp(0.0, 1.0);
    final target = amount >= 0 ? 0.0 : 1.0;
    return Color.from(
      alpha: c.a,
      red: c.r + (target - c.r) * t,
      green: c.g + (target - c.g) * t,
      blue: c.b + (target - c.b) * t,
    );
  }

  static Color withAlpha(Color c, double a) => c.withValues(alpha: a);
}

Paint fill(Color c) => Paint()
  ..color = c
  ..isAntiAlias = true;

Paint stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..isAntiAlias = true;

RRect rr(double l, double t, double r, double b, double rad) =>
    RRect.fromLTRBR(l, t, r, b, Radius.circular(rad));

/// Rounded rect with different radii at the rear (left) and front (right).
RRect carRR(
  double l,
  double t,
  double r,
  double b,
  double rear,
  double front,
) => RRect.fromLTRBAndCorners(
  l,
  t,
  r,
  b,
  topLeft: Radius.circular(rear),
  bottomLeft: Radius.circular(rear),
  topRight: Radius.circular(front),
  bottomRight: Radius.circular(front),
);
