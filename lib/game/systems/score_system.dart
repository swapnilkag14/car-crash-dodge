import 'package:flame/components.dart';

import '../config/tuning.dart';

/// Survival time, coins, crash combo and drift bonus for the current run.
///
/// score = time × pointsPerSecond + coins × pointsPerCoin + drift bonus.
/// Crash coins are multiplied by the current combo.
class ScoreSystem extends Component {
  double elapsed = 0;
  int coins = 0;
  int driftBonus = 0;

  /// Current combo (1 = single crash). Resets after [Tuning.comboWindow].
  int combo = 0;
  int bestCombo = 0;
  double _comboTimer = 0;

  /// Drift in progress.
  double _driftTime = 0;
  double _driftPoints = 0;
  double _driftGrace = 0;

  bool running = true;

  int get score =>
      (elapsed * Tuning.pointsPerSecond).floor() +
      coins * Tuning.pointsPerCoin +
      driftBonus;

  /// Points the current drift would bank if it ended now.
  int get pendingDrift =>
      _driftTime >= Tuning.driftMinTime ? _driftPoints.floor() : 0;

  /// Records one crash and returns the coins it earned.
  int registerCrash() {
    combo = _comboTimer > 0 ? combo + 1 : 1;
    if (combo > bestCombo) bestCombo = combo;
    _comboTimer = Tuning.comboWindow;
    final earned = Tuning.coinsPerCrash * combo;
    coins += earned;
    return earned;
  }

  void addCoins(int n) => coins += n;

  /// Feeds one frame of drift state. Returns the points banked when a drift
  /// ends (0 otherwise). Faster drifts earn more per second.
  int trackDrift(
    double dt, {
    required bool slipping,
    required double speedRatio,
  }) {
    if (!running) return 0;
    if (slipping && speedRatio >= Tuning.driftMinSpeedRatio) {
      _driftTime += dt;
      _driftPoints += dt * Tuning.driftPointsPerSecond * (0.5 + speedRatio);
      _driftGrace = Tuning.driftGraceTime;
      return 0;
    }
    if (_driftTime == 0) return 0;
    _driftGrace -= dt;
    if (_driftGrace > 0) return 0;
    return _endDrift();
  }

  /// Ends the current drift (e.g. on a hit) and banks it if long enough.
  int _endDrift() {
    final banked = pendingDrift;
    driftBonus += banked;
    _driftTime = 0;
    _driftPoints = 0;
    _driftGrace = 0;
    return banked;
  }

  /// A hit cancels the drift in progress without banking it.
  void breakDrift() {
    _driftTime = 0;
    _driftPoints = 0;
    _driftGrace = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!running) return;
    elapsed += dt;
    if (_comboTimer > 0) {
      _comboTimer -= dt;
      if (_comboTimer <= 0) combo = 0;
    }
  }

  void reset() {
    elapsed = 0;
    coins = 0;
    driftBonus = 0;
    combo = 0;
    bestCombo = 0;
    _comboTimer = 0;
    breakDrift();
    running = true;
  }
}
