import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../game/config/tuning.dart';
import '../../game/crash_game.dart';

/// Shows speed, slipAmount, isDrifting and FPS. Refreshes on a throttled ticker.
class DebugOverlay extends StatefulWidget {
  const DebugOverlay({super.key, required this.game});

  final CrashGame game;

  @override
  State<DebugOverlay> createState() => _DebugOverlayState();
}

class _DebugOverlayState extends State<DebugOverlay>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final seconds = (elapsed - _last).inMicroseconds / 1e6;
      if (seconds >= Tuning.debugRefreshInterval) {
        _last = elapsed;
        setState(() {});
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
    final g = widget.game;
    final p = g.player.physics;
    final s = g.score;
    final text =
        'FPS     ${g.fps.fps.toStringAsFixed(0)}\n'
        'speed   ${p.speed.toStringAsFixed(0)} / '
        '${p.tuning.maxSpeed.toStringAsFixed(0)}\n'
        'slip    ${p.slipAmount.toStringAsFixed(2)}\n'
        'drift   ${p.isDrifting}\n'
        'hp      ${g.player.hp}\n'
        'time    ${s.elapsed.toStringAsFixed(1)}\n'
        'score   ${s.score}  coins ${s.coins}  combo ${s.combo}\n'
        'enemies ${g.spawner.active.length} / ${g.spawner.currentCap}';
    return SafeArea(
      child: Align(
        alignment: Alignment.topLeft,
        child: IgnorePointer(
          child: Container(
            margin: const EdgeInsets.only(left: 8, top: Tuning.hudRowHeight),
            padding: const EdgeInsets.all(8),
            color: Palette.debugBackground,
            child: Text(
              text,
              style: const TextStyle(
                color: Palette.debugText,
                fontFamily: 'monospace',
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small always-visible button that toggles [DebugOverlay].
class DebugToggle extends StatelessWidget {
  const DebugToggle({super.key, required this.game});

  final CrashGame game;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.only(top: Tuning.hudRowHeight, right: 8),
          child: TextButton(
            onPressed: game.toggleDebug,
            child: const Text(
              'DBG',
              style: TextStyle(color: Palette.debugText),
            ),
          ),
        ),
      ),
    );
  }
}
