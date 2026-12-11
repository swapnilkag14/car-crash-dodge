// Renders a few headless screenshots of the real game to tool/art/shots/
// for eyeballing art, shadows and HUD. Not part of `flutter test`.
//
//   flutter test tool/art/screenshot_test.dart
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:crash_arena/game/art/art_atlas.dart';
import 'package:crash_arena/game/config/tuning.dart';
import 'package:crash_arena/game/crash_game.dart';
import 'package:crash_arena/services/save_service.dart';
import 'package:crash_arena/ui/overlays/drift_button.dart';
import 'package:crash_arena/ui/overlays/garage.dart';
import 'package:crash_arena/ui/overlays/hud.dart';
import 'package:crash_arena/ui/overlays/main_menu.dart';
import 'package:crash_arena/ui/overlays/nitro_button.dart';
import 'package:crash_arena/ui/ui_assets.dart';
import 'package:flame/cache.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('screenshots', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.runAsync(() async {
      final font = FontLoader('LilitaOne')
        ..addFont(rootBundle.load('assets/fonts/LilitaOne-Regular.ttf'));
      await font.load();
    });
    final atlas = await tester.runAsync(
      () => ArtAtlas.load(Images(prefix: 'assets/images/'), 2.75),
    );
    final save = SaveService.memory()..totalCoins = 750;
    final game = CrashGame(save: save, preloadedAtlas: atlas);
    final shotKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'LilitaOne'),
        home: RepaintBoundary(
          key: shotKey,
          child: Scaffold(
            body: GameWidget<CrashGame>(
              game: game,
              overlayBuilderMap: {
                CrashGame.overlayMainMenu: (_, g) => MainMenu(game: g),
                CrashGame.overlayGarage: (_, g) => Garage(game: g),
                CrashGame.overlayHud: (_, g) => Hud(game: g),
                CrashGame.overlayDriftButton: (_, g) => DriftButton(game: g),
                CrashGame.overlayNitroButton: (_, g) => NitroButton(game: g),
                for (final k in [
                  CrashGame.overlayPauseMenu,
                  CrashGame.overlayDebug,
                  CrashGame.overlayDebugToggle,
                  CrashGame.overlayGameOver,
                ])
                  k: (_, _) => const SizedBox.shrink(),
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Asset images (logo, icons) decode for real.
    final ctx = tester.element(find.byType(GameWidget<CrashGame>));
    await tester.runAsync(() => UiAssets.precache(ctx));

    Directory('tool/art/shots').createSync(recursive: true);
    Future<void> shot(String name) async {
      // Lets the HUD ticker refresh timer/score.
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();
      await tester.runAsync(() async {
        final boundary =
            shotKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final img = await boundary.toImage(pixelRatio: 1.5);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File(
          'tool/art/shots/$name.png',
        ).writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    void drive(double seconds, {double turn = 1}) {
      const dt = 1 / 60;
      for (var i = 0; i < seconds * 60; i++) {
        final t = i * dt;
        // Circle so chasers catch up and crash around us.
        final a = t * 1.6 * turn;
        game.joystick.delta.setValues(
          Tuning.joystickSize / 2 * 0.9 * cos(a),
          Tuning.joystickSize / 2 * 0.9 * sin(a),
        );
        game.driftHeld = (i ~/ 70).isEven;
        game.update(dt);
      }
    }

    await shot('1_menu');

    game.openGarage();
    await tester.pump();
    await shot('2_garage');
    game.closeGarage();

    for (final arena in ArenaId.values) {
      game.selectArena(arena);
      game.startRun();
      drive(arena == ArenaId.snow ? 14 : 22);
      // ignore: avoid_print
      print(
        '${arena.name}: state=${game.state} t=${game.score.elapsed.toStringAsFixed(1)} enemies=${game.spawner.active.length} player=${game.player.position} hp=${game.player.hp}',
      );
      await shot('3_run_${arena.name}');
      game.goToMenu();
    }
  });
}
