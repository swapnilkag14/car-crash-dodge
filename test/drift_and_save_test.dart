import 'package:crash_arena/game/config/tuning.dart';
import 'package:crash_arena/game/physics/car_physics.dart';
import 'package:crash_arena/game/systems/score_system.dart';
import 'package:crash_arena/services/save_service.dart';
import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('drift bonus', () {
    test('a long drift banks points once it ends', () {
      final s = ScoreSystem();
      for (var i = 0; i < 60; i++) {
        expect(s.trackDrift(1 / 60, slipping: true, speedRatio: 1), 0);
      }
      expect(s.pendingDrift, greaterThan(0));
      var banked = 0;
      for (var i = 0; i < 60 && banked == 0; i++) {
        banked = s.trackDrift(1 / 60, slipping: false, speedRatio: 1);
      }
      expect(banked, greaterThan(0));
      expect(s.driftBonus, banked);
    });

    test('a short wobble earns nothing', () {
      final s = ScoreSystem();
      for (var i = 0; i < 10; i++) {
        s.trackDrift(1 / 60, slipping: true, speedRatio: 1);
      }
      for (var i = 0; i < 60; i++) {
        s.trackDrift(1 / 60, slipping: false, speedRatio: 1);
      }
      expect(s.driftBonus, 0);
    });

    test('slow sliding does not count', () {
      final s = ScoreSystem();
      for (var i = 0; i < 120; i++) {
        s.trackDrift(1 / 60, slipping: true, speedRatio: 0.1);
      }
      expect(s.pendingDrift, 0);
    });

    test('breakDrift throws away the drift in progress', () {
      final s = ScoreSystem();
      for (var i = 0; i < 90; i++) {
        s.trackDrift(1 / 60, slipping: true, speedRatio: 1);
      }
      s.breakDrift();
      expect(s.pendingDrift, 0);
    });
  });

  test('nitro speed scale raises top speed, which then decays back', () {
    final car = CarPhysics(Tuning.player);
    final input = Vector2(1, 0);
    car
      ..speedScale = Tuning.nitroSpeedScale
      ..accelScale = Tuning.nitroAccelScale;
    for (var i = 0; i < 300; i++) {
      car.update(1 / 60, input, handbrake: false);
    }
    expect(car.speed, greaterThan(Tuning.player.maxSpeed * 1.2));
    car
      ..speedScale = 1
      ..accelScale = 1;
    for (var i = 0; i < 300; i++) {
      car.update(1 / 60, input, handbrake: false);
    }
    expect(car.speed, lessThanOrEqualTo(Tuning.player.maxSpeed + 1e-6));
  });

  test('save keeps the best score and banks coins', () {
    final save = SaveService.memory();
    expect(save.recordRun(score: 100, time: 30, coins: 5), isTrue);
    expect(save.recordRun(score: 80, time: 40, coins: 7), isFalse);
    expect(save.bestScore, 100);
    expect(save.bestTime, 40);
    expect(save.totalCoins, 12);
  });
}
