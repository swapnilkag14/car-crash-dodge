import 'package:crash_arena/game/art/art_atlas.dart';
import 'package:crash_arena/game/config/tuning.dart';
import 'package:crash_arena/game/crash_game.dart';
import 'package:crash_arena/services/save_service.dart';
import 'package:flame/cache.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Boots the whole game headless and simulates runs by calling update()
/// directly. Audio fails to start in tests and switches itself off.
void main() {
  testWidgets('menu → long run → wreck → game over → restart → menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    // Art loads from real assets, so it needs real async (outside the fake
    // clock); the game then starts without waiting on file I/O.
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
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.state, GameState.menu);
    expect(game.atlas.scale, 3); // dpr 2.75 → 3x art

    // Garage: can't afford, then can; arena switch reaches the physics.
    final drifter = Tuning.carById('drifter');
    expect(game.buyCar(drifter), isFalse);
    game.save.totalCoins = drifter.price;
    expect(game.buyCar(drifter), isTrue);
    expect(game.save.totalCoins, 0);
    game.selectCar(drifter.id);
    expect(game.player.physics.tuning, drifter.car);
    game.selectArena(ArenaId.snow);
    expect(
      game.player.physics.surfaceGrip,
      Tuning.arena(ArenaId.snow).gripScale,
    );
    game.selectArena(ArenaId.city);

    game.startRun();
    expect(game.state, GameState.playing);

    // Drive in a wide circle with drift for 4 simulated minutes, so every
    // enemy type unlocks, obstacles stream in and out, pickups spawn.
    const dt = 1 / 60;
    var maxEnemies = 0;
    var sawTypes = <EnemyType>{};
    for (var i = 0; i < 60 * 240 && game.state == GameState.playing; i++) {
      final a = i * dt * 0.8;
      game.joystick.delta.setValues(
        Tuning.joystickSize / 2 * 0.9 * -1 * (a.remainder(6.28) - 3.14).sign,
        Tuning.joystickSize / 2 * 0.9,
      );
      game.driftHeld = (i ~/ 90).isEven;
      if (i % 600 == 0) game.nitro.fill();
      if (i % 600 == 1) game.nitro.fire();
      // Let async loads finish so new enemies mount (on a device this
      // happens between frames on its own).
      if (i % 10 == 0) await tester.pump();
      game.update(dt);
      maxEnemies = maxEnemies > game.spawner.active.length
          ? maxEnemies
          : game.spawner.active.length;
      for (final e in game.spawner.active) {
        sawTypes.add(e.type);
      }
      // Keep the player alive long enough to see the late types.
      if (game.player.hp < 2) game.player.repair();
    }
    expect(game.state, GameState.playing);
    expect(game.score.elapsed, greaterThan(200));
    expect(maxEnemies, lessThanOrEqualTo(Tuning.maxEnemiesEnd));
    expect(sawTypes, contains(EnemyType.chaser));
    expect(sawTypes.length, greaterThanOrEqualTo(3));
    // No wrecked enemy may linger in the active list (pool leak).
    await tester.pump();
    game.update(dt);
    expect(game.spawner.active.where((e) => !e.alive), isEmpty);

    // Regression: an enemy wrecked in the same frame it spawned (before it
    // mounted) must still go back to its pool.
    // Clear the arena first so the chaser pool has room.
    game.spawner.enabled = false;
    for (final e in List.of(game.spawner.active)) {
      e.destroy();
    }
    for (var i = 0; i < 3; i++) {
      await tester.pump();
      game.update(dt);
    }
    expect(game.spawner.active, isEmpty);
    game.spawner.spawnForTest(EnemyType.chaser);
    expect(game.spawner.active, hasLength(1));
    final fresh = game.spawner.active.single;
    expect(fresh.isMounted, isFalse);
    game.rules.wreck(fresh); // same frame as the spawn
    for (var i = 0; i < 5; i++) {
      await tester.pump();
      game.update(dt);
    }
    expect(game.spawner.active, isEmpty);
    game.spawner.enabled = true;

    // Now let the player die.
    game.player
      ..hp = 1
      ..hasShield = false;
    var guard = 0;
    while (game.state == GameState.playing && guard++ < 60 * 120) {
      game.joystick.delta.setZero();
      game.update(dt);
      if (game.state == GameState.playing && guard % 30 == 0) {
        // Force contact if traffic is slow: drop an enemy on the player.
        if (game.spawner.active.isNotEmpty) {
          final e = game.spawner.active.first;
          if (e.alive) game.rules.enemyContact(e, game.player);
        }
      }
    }
    expect(game.state, GameState.wrecked);
    for (var i = 0; i < 120 && game.state == GameState.wrecked; i++) {
      game.update(dt);
    }
    expect(game.state, GameState.gameOver);
    expect(game.save.bestScore, greaterThan(0));

    game.startRun();
    game.update(dt);
    expect(game.state, GameState.playing);
    expect(game.player.hp, Tuning.playerMaxHp);
    expect(game.score.elapsed, lessThan(1));
    // Pools are back: nothing alive right after restart.
    expect(game.spawner.active.where((e) => e.alive), isEmpty);

    game.pause();
    expect(game.state, GameState.paused);
    game.resume();
    expect(game.state, GameState.playing);
    game.goToMenu();
    game.update(dt);
    expect(game.state, GameState.menu);
  });
}
