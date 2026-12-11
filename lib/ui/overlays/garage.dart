import 'package:flutter/material.dart';

import '../../game/art/art_atlas.dart';
import '../../game/config/tuning.dart';
import '../../game/crash_game.dart';
import '../ui_assets.dart';
import 'menu_widgets.dart';

/// Garage: browse cars, buy with banked coins, pick the one to drive.
class Garage extends StatefulWidget {
  const Garage({super.key, required this.game});

  final CrashGame game;

  @override
  State<Garage> createState() => _GarageState();
}

class _GarageState extends State<Garage> {
  CrashGame get game => widget.game;

  void _tap(CarSpec spec) {
    setState(() {
      if (game.save.owns(spec.id)) {
        game.selectCar(spec.id);
      } else if (game.buyCar(spec)) {
        game.selectCar(spec.id);
        game.audio.playCoin();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final save = game.save;
    return ColoredBox(
      color: Palette.gameOverScrim,
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            const MenuTitle('GARAGE'),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: CoinAmount(save.totalCoins),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  for (final spec in Tuning.garage)
                    _CarCard(
                      spec: spec,
                      atlas: game.atlas,
                      owned: save.owns(spec.id),
                      selected: save.selectedCar == spec.id,
                      affordable: save.totalCoins >= spec.price,
                      onTap: () => _tap(spec),
                    ),
                ],
              ),
            ),
            MenuButton('BACK', onPressed: game.closeGarage, primary: false),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _CarCard extends StatelessWidget {
  const _CarCard({
    required this.spec,
    required this.atlas,
    required this.owned,
    required this.selected,
    required this.affordable,
    required this.onTap,
  });

  final CarSpec spec;
  final ArtAtlas atlas;
  final bool owned, selected, affordable;
  final VoidCallback onTap;

  static double _norm(double v, double lo, double hi) =>
      ((v - lo) / (hi - lo)).clamp(0.08, 1.0);

  @override
  Widget build(BuildContext context) {
    final c = spec.car;
    final String action;
    if (selected) {
      action = 'DRIVING';
    } else if (owned) {
      action = 'SELECT';
    } else {
      action = '${spec.price} coins';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: selected ? Palette.cardSelected : Palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? Palette.cardOutline : Colors.transparent,
            width: 3,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: owned || affordable ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Opacity(
                  opacity: owned || affordable ? 1 : 0.5,
                  child: SizedBox(
                    width: 104,
                    height: 64,
                    child: CustomPaint(
                      painter: AtlasSpritePainter(atlas, 'car_${spec.id}_0'),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        spec.name,
                        style: const TextStyle(
                          color: Palette.menuText,
                          fontSize: 22,
                        ),
                      ),
                      Text(
                        spec.blurb,
                        style: const TextStyle(
                          color: Palette.menuSubtle,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _StatBar(
                        'SPEED',
                        _norm(
                          c.maxSpeed,
                          Tuning.statSpeedMin,
                          Tuning.statSpeedMax,
                        ),
                      ),
                      _StatBar(
                        'ACCEL',
                        _norm(
                          c.acceleration,
                          Tuning.statAccelMin,
                          Tuning.statAccelMax,
                        ),
                      ),
                      _StatBar(
                        'TURN',
                        _norm(
                          c.turnSpeed,
                          Tuning.statTurnMin,
                          Tuning.statTurnMax,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        action,
                        style: TextStyle(
                          color: selected
                              ? Palette.sunflower
                              : owned || affordable
                              ? Palette.menuText
                              : Palette.locked,
                          fontSize: 16,
                        ),
                      ),
                    ],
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

class _StatBar extends StatelessWidget {
  const _StatBar(this.label, this.value);

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              label,
              style: const TextStyle(color: Palette.menuSubtle, fontSize: 11),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 7,
                color: Palette.statBar,
                backgroundColor: Palette.statBarEmpty,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws one atlas frame scaled to fit its box (for Flutter widgets).
class AtlasSpritePainter extends CustomPainter {
  AtlasSpritePainter(this.atlas, this.frame);

  final ArtAtlas atlas;
  final String frame;

  @override
  void paint(Canvas canvas, Size size) {
    final src = atlas.pixelRect(frame);
    final scale = (size.width / src.width) < (size.height / src.height)
        ? size.width / src.width
        : size.height / src.height;
    final w = src.width * scale;
    final h = src.height * scale;
    final dst = Rect.fromLTWH(
      (size.width - w) / 2,
      (size.height - h) / 2,
      w,
      h,
    );
    canvas.drawImageRect(atlas.image, src, dst, ArtAtlas.spritePaint);
  }

  @override
  bool shouldRepaint(AtlasSpritePainter old) => old.frame != frame;
}
