import 'package:crash_arena/game/config/tuning.dart';
import 'package:crash_arena/game/systems/audio_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('music intensity: quiet start, full when crowded + combo + late', () {
    final calm = AudioSystem.runIntensity(
      enemies: 0,
      cap: 4,
      combo: 0,
      elapsed: 0,
    );
    expect(calm, 0);
    expect(calm < Tuning.drumsInFrom, isTrue); // drums silent at start

    final busy = AudioSystem.runIntensity(
      enemies: 4,
      cap: 8,
      combo: 0,
      elapsed: 30,
    );
    expect(busy > Tuning.drumsInFrom, isTrue); // drums join
    expect(busy < Tuning.leadInFrom, isTrue); // lead still out

    final chaos = AudioSystem.runIntensity(
      enemies: 14,
      cap: 14,
      combo: 3,
      elapsed: 200,
    );
    expect(chaos, 1);
  });
}
