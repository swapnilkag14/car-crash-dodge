import 'package:flutter/material.dart';

import '../../game/config/tuning.dart';
import '../../game/crash_game.dart';
import 'menu_widgets.dart';

/// Shown after the player is wrecked. Placeholder layout until Milestone 5.
class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({super.key, required this.game});

  final CrashGame game;

  @override
  Widget build(BuildContext context) {
    final s = game.score;
    return MenuScrim(
      children: [
        const MenuTitle('WRECKED', color: Palette.gameOverTitle),
        const SizedBox(height: 20),
        if (game.lastRunWasBest) const MenuLine('NEW BEST!'),
        MenuLine('Score  ${s.score}'),
        MenuLine('Time  ${formatTime(s.elapsed)}'),
        MenuLine('Coins  ${s.coins}'),
        MenuLine('Drift bonus  ${s.driftBonus}'),
        MenuLine('Best combo  ×${s.bestCombo}'),
        MenuLine('Best score  ${game.save.bestScore}', subtle: true),
        const SizedBox(height: 14),
        MenuButton('RESTART', onPressed: game.startRun),
        MenuButton('MAIN MENU', onPressed: game.goToMenu, primary: false),
      ],
    );
  }
}
