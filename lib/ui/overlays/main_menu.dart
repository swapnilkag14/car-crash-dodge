import 'package:flutter/material.dart';

import '../../game/config/tuning.dart';
import '../../game/crash_game.dart';
import '../ui_assets.dart';
import 'garage.dart';
import 'menu_widgets.dart';

/// Title screen: best score/time, coins, current car, arena choice, Play.
class MainMenu extends StatefulWidget {
  const MainMenu({super.key, required this.game});

  final CrashGame game;

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  CrashGame get game => widget.game;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    UiAssets.precache(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = game.save;
    return MenuScrim(
      children: [
        Image.asset(
          UiAssets.logo,
          width: 280,
          filterQuality: FilterQuality.medium,
        ),
        const SizedBox(height: 20),
        MenuLine('Best score  ${s.bestScore}'),
        MenuLine('Best time  ${formatTime(s.bestTime)}'),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: CoinAmount(s.totalCoins),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: 120,
          height: 70,
          child: CustomPaint(
            painter: AtlasSpritePainter(game.atlas, 'car_${s.selectedCar}_0'),
          ),
        ),
        MenuLine(game.car.name, subtle: true),
        const SizedBox(height: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final a in Tuning.arenas)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(a.name),
                  selected: s.selectedArena == a.id,
                  showCheckmark: false,
                  selectedColor: Palette.sunflower,
                  backgroundColor: Palette.card,
                  labelStyle: TextStyle(
                    fontSize: 16,
                    color: s.selectedArena == a.id
                        ? Palette.ink
                        : Palette.menuText,
                  ),
                  onSelected: (_) => setState(() => game.selectArena(a.id)),
                ),
              ),
          ],
        ),
        if (Tuning.arena(s.selectedArena).gripScale < 1)
          const MenuLine('Slippery surface!', subtle: true),
        const SizedBox(height: 4),
        MenuButton('PLAY', onPressed: game.startRun),
        MenuButton('GARAGE', onPressed: game.openGarage, primary: false),
        VibrationToggle(game: game),
        const SizedBox(height: 20),
        const MenuLine(
          'Joystick to steer · DRIFT to slide · NITRO when charged\n'
          'Make chasers crash into each other and into obstacles',
          subtle: true,
        ),
      ],
    );
  }
}
