import '../../config/tuning.dart';
import '../enemy_car.dart';

/// Faster chaser with a flashing light bar (two sprite frames). The spawner
/// announces it with a siren warning before it arrives.
class PoliceCar extends EnemyCar {
  PoliceCar({
    required super.onReleased,
    required super.skids,
    required super.smoke,
  }) : super(
         type: EnemyType.police,
         frameNames: const ['enemy_police_0', 'enemy_police_1'],
       );

  @override
  int get frameIndex => (age / Tuning.policeLightInterval).floor() & 1;
}
