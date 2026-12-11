import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';

import 'alpha_paints.dart';

/// Fixed-capacity particle system stored as flat arrays. Live particles are
/// packed in [0, count); a dead one is replaced by the last, so nothing is
/// allocated while running. Each particle fades out and lerps its radius.
class ParticlePool extends Component {
  ParticlePool({
    required this.capacity,
    required this.palettes,
    required this.drag,
    super.priority,
  }) : _x = Float32List(capacity),
       _y = Float32List(capacity),
       _vx = Float32List(capacity),
       _vy = Float32List(capacity),
       _age = Float32List(capacity),
       _life = Float32List(capacity),
       _r0 = Float32List(capacity),
       _r1 = Float32List(capacity),
       _a0 = Float32List(capacity),
       _color = Uint8List(capacity),
       _dragOf = Float32List(capacity);

  final int capacity;

  /// Default velocity kept per 60 fps frame.
  final double drag;
  final List<AlphaPaints> palettes;

  final Float32List _x, _y, _vx, _vy, _age, _life, _r0, _r1, _a0, _dragOf;
  final Uint8List _color;
  int count = 0;

  /// Adds a particle; silently dropped when the pool is full.
  void emit({
    required double x,
    required double y,
    double vx = 0,
    double vy = 0,
    required double life,
    required double startRadius,
    required double endRadius,
    required double alpha,
    int color = 0,
    double? particleDrag,
  }) {
    if (count >= capacity) return;
    final i = count++;
    _x[i] = x;
    _y[i] = y;
    _vx[i] = vx;
    _vy[i] = vy;
    _age[i] = 0;
    _life[i] = life;
    _r0[i] = startRadius;
    _r1[i] = endRadius;
    _a0[i] = alpha;
    _color[i] = color;
    _dragOf[i] = particleDrag ?? drag;
  }

  void clear() => count = 0;

  @override
  void update(double dt) {
    final frames = dt * 60;
    var i = 0;
    while (i < count) {
      _age[i] += dt;
      if (_age[i] >= _life[i]) {
        _moveLastInto(i);
        continue; // re-check slot i, it now holds another particle
      }
      final k = pow(_dragOf[i], frames).toDouble();
      _vx[i] *= k;
      _vy[i] *= k;
      _x[i] += _vx[i] * dt;
      _y[i] += _vy[i] * dt;
      i++;
    }
  }

  void _moveLastInto(int i) {
    final last = --count;
    if (i == last) return;
    _x[i] = _x[last];
    _y[i] = _y[last];
    _vx[i] = _vx[last];
    _vy[i] = _vy[last];
    _age[i] = _age[last];
    _life[i] = _life[last];
    _r0[i] = _r0[last];
    _r1[i] = _r1[last];
    _a0[i] = _a0[last];
    _color[i] = _color[last];
    _dragOf[i] = _dragOf[last];
  }

  @override
  void render(Canvas canvas) {
    for (var i = 0; i < count; i++) {
      final t = _age[i] / _life[i];
      final palette = palettes[_color[i]];
      final level = palette.levelOf(_a0[i] * (1 - t));
      if (level == 0) continue;
      final r = _r0[i] + (_r1[i] - _r0[i]) * t;
      canvas.drawCircle(Offset(_x[i], _y[i]), r, palette.at(level));
    }
  }
}
