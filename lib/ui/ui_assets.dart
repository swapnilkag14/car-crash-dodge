import 'package:flutter/material.dart';

import '../game/config/tuning.dart';

/// Paths of the UI images in assets/images/ui/.
abstract final class UiAssets {
  static const logo = 'assets/images/ui/logo.png';
  static const heart = 'assets/images/ui/icon_heart.png';
  static const coin = 'assets/images/ui/icon_coin.png';
  static const pause = 'assets/images/ui/icon_pause.png';
  static const drift = 'assets/images/ui/icon_drift.png';
  static const nitro = 'assets/images/ui/icon_nitro.png';

  static const all = [logo, heart, coin, pause, drift, nitro];

  /// Decode everything up front so HUD icons don't pop in on the first run.
  static Future<void> precache(BuildContext context) =>
      Future.wait([for (final a in all) precacheImage(AssetImage(a), context)]);
}

/// A square UI image. [dimmed] greys it out (empty heart, nitro not ready).
class GameIcon extends StatelessWidget {
  const GameIcon(
    this.asset, {
    super.key,
    required this.size,
    this.dimmed = false,
  });

  final String asset;
  final double size;
  final bool dimmed;

  static const _grey = ColorFilter.matrix([
    0.33, 0.33, 0.33, 0, 0, //
    0.33, 0.33, 0.33, 0, 0, //
    0.33, 0.33, 0.33, 0, 0, //
    0, 0, 0, 0.45, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final img = Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
    );
    return dimmed ? ColorFiltered(colorFilter: _grey, child: img) : img;
  }
}

/// Coin icon + amount, for menus.
class CoinAmount extends StatelessWidget {
  const CoinAmount(this.amount, {super.key, this.size = 22, this.style});

  final int amount;
  final double size;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GameIcon(UiAssets.coin, size: size),
        const SizedBox(width: 6),
        Text(
          '$amount',
          style:
              style ?? TextStyle(color: Palette.menuText, fontSize: size * 0.9),
        ),
      ],
    );
  }
}
