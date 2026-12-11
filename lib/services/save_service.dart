import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/config/tuning.dart';

/// Tiny local save: best score/time, banked coins, owned + selected car and
/// selected arena. Falls back to in-memory values if storage is unavailable.
class SaveService {
  SaveService._(this._prefs);

  static const _kBestScore = 'best_score';
  static const _kBestTime = 'best_time';
  static const _kTotalCoins = 'total_coins';
  static const _kOwnedCars = 'owned_cars';
  static const _kSelectedCar = 'selected_car';
  static const _kSelectedArena = 'selected_arena';
  static const _kVibration = 'vibration';

  final SharedPreferences? _prefs;

  int bestScore = 0;
  double bestTime = 0;
  int totalCoins = 0;
  Set<String> ownedCars = {Tuning.garage.first.id};
  String selectedCar = Tuning.garage.first.id;
  ArenaId selectedArena = ArenaId.desert;
  bool vibration = true;

  static Future<SaveService> load() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } on Object catch (e) {
      debugPrint('SaveService: storage unavailable, not persisting ($e)');
    }
    final s = SaveService._(prefs);
    if (prefs == null) return s;
    s.bestScore = prefs.getInt(_kBestScore) ?? 0;
    s.bestTime = prefs.getDouble(_kBestTime) ?? 0;
    s.totalCoins = prefs.getInt(_kTotalCoins) ?? 0;
    s.ownedCars = {
      Tuning.garage.first.id,
      ...?prefs.getStringList(_kOwnedCars),
    };
    final car = prefs.getString(_kSelectedCar);
    if (car != null && s.ownedCars.contains(car)) s.selectedCar = car;
    final arena = prefs.getString(_kSelectedArena);
    s.selectedArena = ArenaId.values.firstWhere(
      (a) => a.name == arena,
      orElse: () => ArenaId.desert,
    );
    s.vibration = prefs.getBool(_kVibration) ?? true;
    return s;
  }

  /// In-memory only (tests).
  factory SaveService.memory() => SaveService._(null);

  /// Records a finished run. Returns true if it set a new best score.
  bool recordRun({
    required int score,
    required double time,
    required int coins,
  }) {
    final isBest = score > bestScore;
    if (isBest) bestScore = score;
    if (time > bestTime) bestTime = time;
    totalCoins += coins;
    _prefs
      ?..setInt(_kBestScore, bestScore)
      ..setDouble(_kBestTime, bestTime)
      ..setInt(_kTotalCoins, totalCoins);
    return isBest;
  }

  bool owns(String carId) => ownedCars.contains(carId);

  /// Buys a car if affordable and not owned. Returns true on success.
  bool buyCar(CarSpec spec) {
    if (owns(spec.id) || totalCoins < spec.price) return false;
    totalCoins -= spec.price;
    ownedCars.add(spec.id);
    _prefs
      ?..setInt(_kTotalCoins, totalCoins)
      ..setStringList(_kOwnedCars, ownedCars.toList());
    return true;
  }

  void selectCar(String carId) {
    if (!owns(carId)) return;
    selectedCar = carId;
    _prefs?.setString(_kSelectedCar, carId);
  }

  void setVibration(bool on) {
    vibration = on;
    _prefs?.setBool(_kVibration, on);
  }

  void selectArena(ArenaId id) {
    selectedArena = id;
    _prefs?.setString(_kSelectedArena, id.name);
  }
}
