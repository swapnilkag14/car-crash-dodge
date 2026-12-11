import 'package:crash_arena/game/config/tuning.dart';
import 'package:crash_arena/game/physics/car_physics.dart';
import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('full throttle accelerates toward max speed and never exceeds it', () {
    final car = CarPhysics(Tuning.player);
    final input = Vector2(1, 0);
    for (var i = 0; i < 600; i++) {
      car.update(1 / 60, input, handbrake: false);
    }
    expect(car.speed, greaterThan(Tuning.player.maxSpeed * 0.5));
    expect(car.speed, lessThanOrEqualTo(Tuning.player.maxSpeed + 1e-6));
  });

  test('physics is roughly frame-rate independent', () {
    double run(int fps) {
      final car = CarPhysics(Tuning.player);
      final input = Vector2(1, 0);
      for (var i = 0; i < fps; i++) {
        car.update(1 / fps, input, handbrake: false);
      }
      return car.speed;
    }

    expect((run(30) - run(120)).abs(), lessThan(15));
  });

  test('handbrake makes the car drift', () {
    final car = CarPhysics(Tuning.player);
    car.update(1 / 60, Vector2(1, 0), handbrake: true);
    expect(car.isDrifting, isTrue);
  });
}
