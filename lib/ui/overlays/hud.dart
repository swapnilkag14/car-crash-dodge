import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../game/config/tuning.dart';
import '../../game/crash_game.dart';
import '../ui_assets.dart';
import 'garage.dart' show AtlasSpritePainter;

/// HP, shield/magnet status, survival timer, live drift counter, score,
/// coins, pause button and the popup (combos, drift bonus, pickups).
class Hud extends StatefulWidget {
  const Hud({super.key, required this.game});

  final CrashGame game;

  @override
  State<Hud> createState() => _HudState();
}

class _HudState extends State<Hud> with TickerProviderStateMixin {
  late final Ticker _ticker;
  late final AnimationController _anim;

  // Last shown values; the HUD rebuilds only when one changes.
  int _hp = Tuning.playerMaxHp, _seconds = 0, _score = 0, _coins = 0;
  int _drift = 0, _magnet = 0;
  bool _shield = false;
  HudPopup? _popup;

  static const _shadow = [
    Shadow(color: Palette.hudShadow, blurRadius: 4, offset: Offset(0, 1)),
  ];
  static const _textStyle = TextStyle(
    color: Palette.hudText,
    fontSize: Tuning.hudFontSize,
    shadows: _shadow,
  );

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (Tuning.comboPopupTime * 1000).round()),
    );
    widget.game.popup.addListener(_onPopup);
    _ticker = createTicker((_) => _poll())..start();
  }

  void _poll() {
    final g = widget.game;
    final p = g.player;
    final hp = p.hp;
    final seconds = g.score.elapsed.floor();
    final score = g.score.score;
    final coins = g.score.coins;
    final drift = g.score.pendingDrift;
    final shield = p.hasShield;
    final magnet = p.magnetTimeLeft.ceil();
    if (hp != _hp ||
        seconds != _seconds ||
        score != _score ||
        coins != _coins ||
        drift != _drift ||
        shield != _shield ||
        magnet != _magnet) {
      setState(() {
        _hp = hp;
        _seconds = seconds;
        _score = score;
        _coins = coins;
        _drift = drift;
        _shield = shield;
        _magnet = magnet;
      });
    }
  }

  void _onPopup() {
    final e = widget.game.popup.value;
    if (e == null) {
      _anim.reset();
      return;
    }
    setState(() => _popup = e);
    _anim.forward(from: 0);
  }

  @override
  void dispose() {
    widget.game.popup.removeListener(_onPopup);
    _ticker.dispose();
    _anim.dispose();
    super.dispose();
  }

  /// Active power-up badge, drawn from the same atlas sprite as the pickup.
  Widget _pickupIcon(String frame) => Padding(
    padding: const EdgeInsets.only(left: 4, right: 2),
    child: SizedBox.square(
      dimension: Tuning.hudIconSize * 1.3,
      child: CustomPaint(painter: AtlasSpritePainter(widget.game.atlas, frame)),
    ),
  );

  static Color _popupColor(PopupKind k) => switch (k) {
    PopupKind.crash => Palette.comboText,
    PopupKind.drift => Palette.driftPopup,
    PopupKind.pickup => Palette.pickupPopup,
  };

  @override
  Widget build(BuildContext context) {
    final time =
        '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}';
    return SafeArea(
      child: Stack(
        children: [
          IgnorePointer(
            child: SizedBox(
              height: Tuning.hudRowHeight,
              child: Padding(
                padding: const EdgeInsets.only(
                  left: Tuning.hudPadding,
                  right: Tuning.hudRowHeight,
                ),
                child: Row(
                  children: [
                    for (var i = 1; i <= Tuning.playerMaxHp; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 3),
                        child: GameIcon(
                          UiAssets.heart,
                          size: Tuning.hudIconSize * 1.25,
                          dimmed: i > _hp,
                        ),
                      ),
                    if (_shield) _pickupIcon('pickup_shield'),
                    if (_magnet > 0) ...[
                      _pickupIcon('pickup_magnet'),
                      Text('$_magnet', style: _textStyle),
                    ],
                    Expanded(
                      child: Text(
                        time,
                        textAlign: TextAlign.center,
                        style: _textStyle,
                      ),
                    ),
                    Text('$_score', style: _textStyle),
                    const SizedBox(width: Tuning.hudPadding),
                    const GameIcon(
                      UiAssets.coin,
                      size: Tuning.hudIconSize * 1.2,
                    ),
                    const SizedBox(width: 4),
                    Text('$_coins', style: _textStyle),
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.topRight,
            child: SizedBox.square(
              dimension: Tuning.hudRowHeight,
              child: IconButton(
                onPressed: widget.game.pause,
                icon: const GameIcon(
                  UiAssets.pause,
                  size: Tuning.hudIconSize * 1.6,
                ),
              ),
            ),
          ),
          if (_drift > 0)
            Align(
              alignment: const Alignment(0, Tuning.driftCounterY),
              child: IgnorePointer(
                child: Text(
                  'Drift $_drift',
                  style: _textStyle.copyWith(color: Palette.driftPopup),
                ),
              ),
            ),
          Align(
            alignment: const Alignment(0, Tuning.comboPopupY),
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _anim,
                builder: (context, _) {
                  final p = _popup;
                  if (!_anim.isAnimating || p == null) {
                    return const SizedBox.shrink();
                  }
                  final v = _anim.value;
                  // Pop in with a small overshoot, hold, then fade out.
                  final scale = v < 0.12
                      ? 0.6 + (1.15 - 0.6) * (v / 0.12)
                      : v < 0.22
                      ? 1.15 - 0.15 * ((v - 0.12) / 0.1)
                      : 1.0;
                  final opacity = v > 0.7 ? 1 - (v - 0.7) / 0.3 : 1.0;
                  return Opacity(
                    opacity: opacity.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: scale,
                      child: Text(
                        p.text,
                        style: TextStyle(
                          color: _popupColor(p.kind),
                          fontSize: Tuning.comboFontSize,
                          shadows: _shadow,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
