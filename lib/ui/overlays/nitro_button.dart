import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../game/config/tuning.dart';
import '../../game/crash_game.dart';

/// Nitro button above the drift button. The ring shows the charge; a press
/// fires the boost when full. Raw [Listener] so it reacts on touch-down and
/// never fights the joystick finger.
class NitroButton extends StatefulWidget {
  const NitroButton({super.key, required this.game});

  final CrashGame game;

  @override
  State<NitroButton> createState() => _NitroButtonState();
}

class _NitroButtonState extends State<NitroButton>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _charge = 0;
  bool _active = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) {
      final n = widget.game.nitro;
      // Rebuild only when the ring visibly changes.
      final c = (n.charge * 50).round() / 50;
      if (c != _charge || n.isActive != _active) {
        setState(() {
          _charge = c;
          _active = n.isActive;
        });
      }
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _charge >= 1 && !_active;
    return Align(
      alignment: Alignment.bottomRight,
      child: Padding(
        padding: EdgeInsets.only(
          right:
              Tuning.driftButtonMarginRight +
              (Tuning.driftButtonSize - Tuning.nitroButtonSize) / 2,
          bottom:
              Tuning.driftButtonMarginBottom +
              Tuning.driftButtonSize +
              Tuning.nitroButtonGap,
        ),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => widget.game.nitro.fire(),
          child: SizedBox.square(
            dimension: Tuning.nitroButtonSize,
            child: CustomPaint(
              painter: _RingPainter(_active ? 1 : _charge),
              child: Container(
                alignment: Alignment.center,
                margin: const EdgeInsets.all(Tuning.nitroRingWidth),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ready || _active
                      ? Palette.nitroButtonReady
                      : Palette.nitroButtonEmpty,
                ),
                child: const Text(
                  'NITRO',
                  style: TextStyle(
                    color: Palette.driftButtonText,
                    fontSize: 13,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress);

  final double progress;

  static final Paint _paint = Paint()
    ..color = Palette.nitroRing
    ..style = PaintingStyle.stroke
    ..strokeWidth = Tuning.nitroRingWidth
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final rect = Offset.zero & size;
    canvas.drawArc(
      rect.deflate(Tuning.nitroRingWidth / 2),
      -pi / 2,
      2 * pi * progress.clamp(0.0, 1.0),
      false,
      _paint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
