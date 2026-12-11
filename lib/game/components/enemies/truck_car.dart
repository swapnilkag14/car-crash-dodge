import '../../config/tuning.dart';
import '../enemy_car.dart';

/// Slow, heavy and big. Destroys other enemies it touches and survives.
class TruckCar extends EnemyCar {
  TruckCar({
    required super.onReleased,
    required super.skids,
    required super.smoke,
  }) : super(type: EnemyType.truck);

  @override
  bool get survivesCrashes => true;
}
