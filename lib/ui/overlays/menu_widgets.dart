import 'package:flutter/material.dart';

import '../../game/config/tuning.dart';
import '../../game/crash_game.dart';

/// Shared building blocks for the menu overlays.
class MenuScrim extends StatelessWidget {
  const MenuScrim({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Palette.gameOverScrim,
      child: SafeArea(
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
  }
}

class MenuTitle extends StatelessWidget {
  const MenuTitle(this.text, {super.key, this.color = Palette.menuTitle});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(color: color, fontSize: 44, letterSpacing: 4),
    );
  }
}

class MenuLine extends StatelessWidget {
  const MenuLine(this.text, {super.key, this.subtle = false});

  final String text;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: subtle ? Palette.menuSubtle : Palette.menuText,
          fontSize: subtle ? 15 : 20,
        ),
      ),
    );
  }
}

class MenuButton extends StatelessWidget {
  const MenuButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.primary = true,
  });

  final String label;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: SizedBox(
        width: 220,
        child: primary
            ? FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Palette.restartButton,
                  foregroundColor: Palette.restartButtonText,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: onPressed,
                child: Text(label, style: const TextStyle(fontSize: 20)),
              )
            : OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Palette.menuText,
                  side: const BorderSide(color: Palette.menuSubtle),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: onPressed,
                child: Text(label, style: const TextStyle(fontSize: 17)),
              ),
      ),
    );
  }
}

String formatTime(double seconds) {
  final s = seconds.floor();
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// "Vibration: ON/OFF" switch row, saved immediately.
class VibrationToggle extends StatefulWidget {
  const VibrationToggle({super.key, required this.game});

  final CrashGame game;

  @override
  State<VibrationToggle> createState() => _VibrationToggleState();
}

class _VibrationToggleState extends State<VibrationToggle> {
  @override
  Widget build(BuildContext context) {
    final on = widget.game.save.vibration;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextButton.icon(
        onPressed: () => setState(() => widget.game.setVibration(!on)),
        icon: Icon(
          on ? Icons.vibration : Icons.mobile_off,
          color: on ? Palette.menuText : Palette.menuSubtle,
        ),
        label: Text(
          'Vibration: ${on ? 'ON' : 'OFF'}',
          style: TextStyle(
            fontSize: 17,
            color: on ? Palette.menuText : Palette.menuSubtle,
          ),
        ),
      ),
    );
  }
}
