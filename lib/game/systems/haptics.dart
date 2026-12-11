import 'package:flame/components.dart';
import 'package:flutter/services.dart';

import '../config/tuning.dart';

/// Phone vibration for impacts. Uses the platform's built-in haptic feedback
/// (no permission, no package). Strength depends on the phone and on its
/// "touch vibration" system setting.
class Haptics extends Component {
  bool enabled = true;
  double _cooldown = 0;

  /// Bumps, shield blocks, obstacle knocks.
  void light() => _fire(HapticFeedback.lightImpact);

  /// Enemy crashes and explosions nearby.
  void medium() => _fire(HapticFeedback.mediumImpact);

  /// Player takes damage or is wrecked. Ignores the cooldown.
  void heavy() {
    if (!enabled) return;
    _cooldown = Tuning.hapticMinInterval;
    HapticFeedback.heavyImpact();
  }

  void _fire(Future<void> Function() f) {
    if (!enabled || _cooldown > 0) return;
    _cooldown = Tuning.hapticMinInterval;
    f();
  }

  @override
  void update(double dt) {
    if (_cooldown > 0) _cooldown -= dt;
  }
}
