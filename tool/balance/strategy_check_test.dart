// Balance check: plays full headless runs with simple "lazy" strategies and
// reports how long each survives. If a no-skill strategy (drive straight,
// stand still) survives as long as real play, the game plays itself.
//
//   flutter test tool/balance/strategy_check_test.dart
//
// Not part of `flutter test` (lives under tool/).
import 'dart:math';

import 'package:crash_arena/game/art/art_atlas.dart';
import 'package:crash_arena/game/config/tuning.dart';
import 'package:crash_arena/game/crash_game.dart';
import 'package:crash_arena/services/save_service.dart';
import 'package:flame/cache.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Strategy = void Function(CrashGame g, double t, Random rng);

const _r = Tuning.joystickSize / 2 * 0.95;

final strategies = <String, Strategy>{
  'straight line': (g, t, _) {
    g.joystick.delta.setValues(0, -_r);
    g.driftHeld = false;
  },
  'stand still': (g, t, _) {
    g.joystick.delta.setZero();
    g.driftHeld = false;
  },
  'circle + drift': (g, t, _) {
    final a = t * 1.6;
    g.joystick.delta.setValues(_r * cos(a), _r * sin(a));
    g.driftHeld = (t * 60).floor() ~/ 70 % 2 == 0;
  },
  'zigzag': (g, t, _) {
    final side = (t / 1.5).floor().isEven ? 1.0 : -1.0;
    g.joystick.delta.setValues(_r * 0.7 * side, -_r * 0.7);
    g.driftHeld = false;
  },
};

void main() {
  testWidgets('strategy check', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    final atlas = await tester.runAsync(
      () => ArtAtlas.load(Images(prefix: 'assets/images/'), 2.75),
    );
    final game = CrashGame(save: SaveService.memory(), preloadedAtlas: atlas);
    await tester.pumpWidget(
      MaterialApp(
        home: GameWidget<CrashGame>(
          game: game,
          overlayBuilderMap: {
            for (final k in [
              CrashGame.overlayMainMenu,
              CrashGame.overlayHud,
              CrashGame.overlayDriftButton,
              CrashGame.overlayNitroButton,
              CrashGame.overlayPauseMenu,
              CrashGame.overlayDebug,
              CrashGame.overlayDebugToggle,
              CrashGame.overlayGameOver,
              CrashGame.overlayGarage,
            ])
              k: (_, _) => const SizedBox.shrink(),
          },
        ),
      ),
    );
    await tester.pump();

    const dt = 1 / 60;
    const cap = 180.0; // seconds simulated per run
    const runsPerStrategy = 6;
    final rng = Random(42);
    final report = StringBuffer()
      ..writeln(
        'Strategy check: $runsPerStrategy runs each, capped at '
        '${cap.toInt()} s',
      )
      ..writeln(
        'strategy          | avg survived | survived cap | avg coins'
        '  | hits in first 60 s',
      );

    for (final arena in [ArenaId.desert]) {
      game.selectArena(arena);
      for (final MapEntry(key: name, value: play) in strategies.entries) {
        var totalTime = 0.0, capped = 0, crashes = 0, earlyHits = 0;
        for (var run = 0; run < runsPerStrategy; run++) {
          game.startRun();
          var t = 0.0;
          var i = 0;
          var hpAt60 = -1;
          while (game.state == GameState.playing && t < cap) {
            play(game, t, rng);
            game.update(dt);
            t += dt;
            if (i++ % 10 == 0) await tester.pump();
            if (hpAt60 < 0 && t >= 60) hpAt60 = game.player.hp;
          }
          if (hpAt60 < 0) hpAt60 = game.player.hp;
          totalTime += game.score.elapsed;
          if (game.state == GameState.playing) capped++;
          crashes += game.score.coins;
          earlyHits += Tuning.playerMaxHp - hpAt60;
          game.goToMenu();
          await tester.pump();
        }
        report.writeln(
          '${name.padRight(17)} | '
          '${(totalTime / runsPerStrategy).toStringAsFixed(0).padLeft(10)} s | '
          '${'$capped/$runsPerStrategy'.padLeft(12)} | '
          '${(crashes / runsPerStrategy).toStringAsFixed(1).padLeft(18)} | '
          '${(earlyHits / runsPerStrategy).toStringAsFixed(1).padLeft(10)}',
        );
      }
    }
    // ignore: avoid_print
    print(report);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
