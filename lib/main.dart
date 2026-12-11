import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/config/tuning.dart';
import 'game/crash_game.dart';
import 'services/save_service.dart';
import 'ui/overlays/debug_overlay.dart';
import 'ui/overlays/drift_button.dart';
import 'ui/overlays/game_over.dart';
import 'ui/overlays/hud.dart';
import 'ui/overlays/garage.dart';
import 'ui/overlays/main_menu.dart';
import 'ui/overlays/nitro_button.dart';
import 'ui/overlays/pause_menu.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final save = await SaveService.load();
  runApp(CrashArenaApp(save: save));
}

class CrashArenaApp extends StatefulWidget {
  const CrashArenaApp({super.key, required this.save});

  final SaveService save;

  @override
  State<CrashArenaApp> createState() => _CrashArenaAppState();
}

class _CrashArenaAppState extends State<CrashArenaApp> {
  late final CrashGame _game = CrashGame(save: widget.save);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Crash Arena',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'LilitaOne',
        colorScheme: ColorScheme.fromSeed(
          seedColor: Palette.sunflower,
          brightness: Brightness.dark,
        ),
      ),
      home: Scaffold(
        body: GameWidget<CrashGame>(
          game: _game,
          overlayBuilderMap: {
            CrashGame.overlayMainMenu: (_, game) => MainMenu(game: game),
            CrashGame.overlayGarage: (_, game) => Garage(game: game),
            CrashGame.overlayHud: (_, game) => Hud(game: game),
            CrashGame.overlayDriftButton: (_, game) => DriftButton(game: game),
            CrashGame.overlayNitroButton: (_, game) => NitroButton(game: game),
            CrashGame.overlayPauseMenu: (_, game) => PauseMenu(game: game),
            CrashGame.overlayDebug: (_, game) => DebugOverlay(game: game),
            CrashGame.overlayDebugToggle: (_, game) => DebugToggle(game: game),
            CrashGame.overlayGameOver: (_, game) => GameOverOverlay(game: game),
          },
        ),
      ),
    );
  }
}
