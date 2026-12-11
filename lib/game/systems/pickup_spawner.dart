import 'dart:math';

import 'package:flame/components.dart';

import '../components/pickup.dart';
import '../config/tuning.dart';
import '../crash_game.dart';

/// Drops pooled pickups around the player on a timer. Coins come in short
/// lines; repair is only offered when the player is damaged.
class PickupSpawner extends Component with HasGameReference<CrashGame> {
  PickupSpawner({Random? random}) : _rng = random ?? Random();

  final Random _rng;
  final List<Pickup> _free = [];
  final List<Pickup> active = [];
  double _timer = Tuning.pickupInterval;
  bool enabled = false;

  @override
  Future<void> onLoad() async {
    for (var i = 0; i < Tuning.pickupPoolSize; i++) {
      _free.add(Pickup(onReleased: _release));
    }
  }

  void _release(Pickup p) {
    active.remove(p);
    _free.add(p);
  }

  void reset() {
    for (final p in List<Pickup>.of(active)) {
      p.collect();
    }
    _timer = Tuning.pickupInterval;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!enabled) return;
    _timer -= dt;
    if (_timer > 0) return;
    _timer = Tuning.pickupInterval;
    if (active.length >= Tuning.maxPickups) return;

    final p = game.player.position;
    final a = _rng.nextDouble() * 2 * pi;
    final d =
        Tuning.pickupSpawnMinDistance +
        _rng.nextDouble() *
            (Tuning.pickupSpawnMaxDistance - Tuning.pickupSpawnMinDistance);
    final x = p.x + cos(a) * d;
    final y = p.y + sin(a) * d;

    final kind = _pickKind();
    if (kind == PickupKind.coin) {
      final n =
          Tuning.coinLineMin +
          _rng.nextInt(Tuning.coinLineMax - Tuning.coinLineMin + 1);
      final dir = _rng.nextDouble() * 2 * pi;
      for (var i = 0; i < n; i++) {
        _spawn(
          kind,
          x + cos(dir) * Tuning.coinLineSpacing * i,
          y + sin(dir) * Tuning.coinLineSpacing * i,
        );
      }
    } else {
      _spawn(kind, x, y);
    }
  }

  void _spawn(PickupKind kind, double x, double y) {
    if (_free.isEmpty) return;
    final p = _free.removeLast()..spawn(kind, x, y);
    active.add(p);
    game.world.add(p);
  }

  PickupKind _pickKind() {
    final damaged = game.player.hp < Tuning.playerMaxHp;
    final repair = damaged ? Tuning.repairWeight : 0.0;
    final total =
        Tuning.coinWeight +
        Tuning.shieldWeight +
        repair +
        Tuning.nitroPickupWeight +
        Tuning.magnetWeight;
    var v = _rng.nextDouble() * total;
    if ((v -= Tuning.coinWeight) < 0) return PickupKind.coin;
    if ((v -= Tuning.shieldWeight) < 0) return PickupKind.shield;
    if ((v -= repair) < 0) return PickupKind.repair;
    if ((v -= Tuning.nitroPickupWeight) < 0) return PickupKind.nitro;
    return PickupKind.magnet;
  }
}
