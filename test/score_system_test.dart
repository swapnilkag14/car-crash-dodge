import 'package:crash_arena/game/config/tuning.dart';
import 'package:crash_arena/game/systems/score_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('crashes inside the combo window stack the multiplier', () {
    final s = ScoreSystem();
    expect(s.registerCrash(), Tuning.coinsPerCrash);
    s.update(Tuning.comboWindow / 2);
    expect(s.registerCrash(), Tuning.coinsPerCrash * 2);
    expect(s.bestCombo, 2);
  });

  test('combo resets after the window expires', () {
    final s = ScoreSystem();
    s.registerCrash();
    s.update(Tuning.comboWindow + 0.01);
    expect(s.combo, 0);
    expect(s.registerCrash(), Tuning.coinsPerCrash);
  });

  test('time stops counting after game over and reset clears the run', () {
    final s = ScoreSystem()..update(2);
    s.running = false;
    s.update(5);
    expect(s.elapsed, 2);
    s.reset();
    expect(s.elapsed, 0);
    expect(s.coins, 0);
  });
}
