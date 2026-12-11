import 'package:flutter/material.dart';

import '../../game/config/tuning.dart';
import '../../game/crash_game.dart';
import '../ui_assets.dart';

/// Hold-to-drift handbrake button, fixed bottom-right.
///
/// Uses a raw [Listener] instead of a tap gesture so a long hold with a
/// wiggling thumb never gets cancelled, and it works alongside a second finger
/// on the joystick.
class DriftButton extends StatefulWidget {
  const DriftButton({super.key, required this.game});

  final CrashGame game;

  @override
  State<DriftButton> createState() => _DriftButtonState();
}

class _DriftButtonState extends State<DriftButton> {
  int _pointers = 0;

  void _set(int delta) {
    setState(() {
      _pointers = (_pointers + delta).clamp(0, 10);
      widget.game.driftHeld = _pointers > 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pressed = _pointers > 0;
    return Align(
      alignment: Alignment.bottomRight,
      child: Padding(
        padding: const EdgeInsets.only(
          right: Tuning.driftButtonMarginRight,
          bottom: Tuning.driftButtonMarginBottom,
        ),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => _set(1),
          onPointerUp: (_) => _set(-1),
          onPointerCancel: (_) => _set(-1),
          child: Container(
            width: Tuning.driftButtonSize,
            height: Tuning.driftButtonSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: pressed
                  ? Palette.driftButtonPressed
                  : Palette.driftButtonIdle,
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GameIcon(UiAssets.drift, size: Tuning.driftButtonSize * 0.5),
                Text(
                  'DRIFT',
                  style: TextStyle(
                    color: Palette.driftButtonText,
                    fontSize: 12,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
