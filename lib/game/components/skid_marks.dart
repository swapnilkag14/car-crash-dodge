import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';

import '../config/tuning.dart';
import '../effects/alpha_paints.dart';

/// Ring buffer of skid-mark line segments that fade out over time.
///
/// Drawing is batched: segments are sorted into alpha buckets and each bucket
/// is drawn with one `drawRawPoints` call, so there are no per-segment
/// allocations.
class SkidMarks extends Component {
  SkidMarks() : super(priority: -50);

  static const int _n = Tuning.skidSegments;

  final Float32List _seg = Float32List(_n * 4); // x1,y1,x2,y2
  final Float32List _born = Float32List(_n);
  final Float32List _alpha = Float32List(_n);
  int _next = 0;
  int _used = 0;
  double _time = 0;

  AlphaPaints _paints = _makePaints(Palette.skidMark);

  static AlphaPaints _makePaints(Color color) => AlphaPaints(
    color,
    levels: 12,
    style: PaintingStyle.stroke,
    strokeWidth: Tuning.skidWidth,
    cap: StrokeCap.round,
  );
  late final List<Float32List> _buckets = List.generate(
    _paints.levels + 1,
    (_) => Float32List(_n * 4),
    growable: false,
  );
  late final Int32List _bucketCount = Int32List(_paints.levels + 1);

  void addSegment(double x1, double y1, double x2, double y2, double alpha) {
    final i = _next;
    _seg[i * 4] = x1;
    _seg[i * 4 + 1] = y1;
    _seg[i * 4 + 2] = x2;
    _seg[i * 4 + 3] = y2;
    _born[i] = _time;
    _alpha[i] = alpha;
    _next = (_next + 1) % _n;
    if (_used < _n) _used++;
  }

  /// Arena-specific mark colour.
  void setColor(Color color) => _paints = _makePaints(color);

  void clear() {
    _used = 0;
    _next = 0;
  }

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    if (_used == 0) return;
    _bucketCount.fillRange(0, _bucketCount.length, 0);
    for (var i = 0; i < _used; i++) {
      final age = _time - _born[i];
      if (age >= Tuning.skidFadeTime) continue;
      final level = _paints.levelOf(
        _alpha[i] * (1 - age / Tuning.skidFadeTime),
      );
      if (level == 0) continue;
      final b = _buckets[level];
      final o = _bucketCount[level] * 4;
      b[o] = _seg[i * 4];
      b[o + 1] = _seg[i * 4 + 1];
      b[o + 2] = _seg[i * 4 + 2];
      b[o + 3] = _seg[i * 4 + 3];
      _bucketCount[level]++;
    }
    for (var l = 1; l < _buckets.length; l++) {
      final c = _bucketCount[l];
      if (c == 0) continue;
      canvas.drawRawPoints(
        PointMode.lines,
        Float32List.sublistView(_buckets[l], 0, c * 4),
        _paints.at(l),
      );
    }
  }
}
