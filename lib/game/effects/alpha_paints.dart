import 'dart:ui';

/// Pre-built paints for one colour at [levels] alpha steps, so effects can
/// fade without creating Paint/Color objects every frame.
class AlphaPaints {
  AlphaPaints(
    Color color, {
    this.levels = 24,
    PaintingStyle style = PaintingStyle.fill,
    double strokeWidth = 0,
    StrokeCap cap = StrokeCap.butt,
  }) : _paints = List.generate(
         levels + 1,
         (i) => Paint()
           ..color = color.withValues(alpha: color.a * i / levels)
           ..style = style
           ..strokeWidth = strokeWidth
           ..strokeCap = cap,
         growable: false,
       );

  final int levels;
  final List<Paint> _paints;

  /// Index of the paint for [alpha] in 0..1 (0 = fully transparent).
  int levelOf(double alpha) => (alpha.clamp(0.0, 1.0) * levels).round();

  Paint at(int level) => _paints[level];

  Paint forAlpha(double alpha) => _paints[levelOf(alpha)];
}
