import 'package:flutter/material.dart';

import '../../game/crash_game.dart';
import 'menu_widgets.dart';

class PauseMenu extends StatelessWidget {
  const PauseMenu({super.key, required this.game});

  final CrashGame game;

  @override
  Widget build(BuildContext context) {
    return MenuScrim(
      children: [
        const MenuTitle('PAUSED'),
        const SizedBox(height: 18),
        MenuButton('RESUME', onPressed: game.resume),
        MenuButton('RESTART', onPressed: game.startRun, primary: false),
        MenuButton('MAIN MENU', onPressed: game.goToMenu, primary: false),
        VibrationToggle(game: game),
      ],
    );
  }
}
