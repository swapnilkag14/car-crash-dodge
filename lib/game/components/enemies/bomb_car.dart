import '../../config/tuning.dart';
import '../enemy_car.dart';

/// Chaser with a sparking fuse (two sprite frames). When wrecked it blasts
/// everything nearby, including the player (see `CrashRules.wreck`).
class BombCar extends EnemyCar {
  BombCar({
    required super.onReleased,
    required super.skids,
    required super.smoke,
  }) : super(
         type: EnemyType.bomb,
         frameNames: const ['enemy_bomb_0', 'enemy_bomb_1'],
       );

  @override
  int get frameIndex => (age / Tuning.bombBlinkInterval).floor() & 1;
}
