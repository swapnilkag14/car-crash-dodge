// Builds the game's sprite atlas and ground tiles.
//
//   flutter test tool/art/generate_art_test.dart
//
// Source art: PNGs in art_src/<group>/<name>.png (cars/, enemies/, obstacles/,
// pickups/, ground/). Any sprite without a source PNG falls back to the vector
// drawing in tool/art/, so a partial art set still works.
//
// Writes, under assets/images/:
//   atlas_2x.png, atlas_3x.png  sprite atlas at 2x / 3x pixel density
//   atlas.json                  frame rects in logical units (× scale = px)
//   ground_<arena>_<n>x.png     seamless ground tiles
// and tool/art/preview_atlas.png (atlas on a checkerboard, for eyeballing).
//
// It lives under tool/ so a plain `flutter test` doesn't run it.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui';

import 'package:crash_arena/game/config/tuning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'cars.dart';
import 'ground.dart';
import 'props.dart';

typedef Draw = void Function(Canvas c);

class _Item {
  _Item(this.name, this.w, this.h, this.draw);
  final String name;
  final double w, h; // logical, margin included
  final Draw draw;
  double x = 0, y = 0;
}

/// A source PNG and the part of it to use (alpha bounds; for a car's damage
/// frames, the union over all four so the car doesn't shift between frames).
class _Src {
  _Src(this.image, this.bounds);
  final ui.Image image;
  Rect bounds;
}

/// Where the source police light bar and bomb fuse are, in source pixels
/// (enemy_police.png / enemy_bomb.png are 1024×560).
const _policeRed = Offset(455, 215);
const _policeBlue = Offset(455, 345);
const _policeGlowRadius = 165.0;
const _bombFuseTip = Offset(500, 42);
const _sparkRadius = 64.0;

Future<Map<String, _Src>> _loadSources() async {
  final out = <String, _Src>{};
  final dir = Directory('art_src');
  if (!dir.existsSync()) return out;
  for (final f in dir.listSync(recursive: true).whereType<File>()) {
    if (!f.path.toLowerCase().endsWith('.png')) continue;
    final name = f.uri.pathSegments.last.replaceAll('.png', '');
    final img = await _decodeBytes(f.readAsBytesSync());
    out[name] = _Src(img, await _alphaBounds(img));
  }
  // Car damage frames share one frame rect.
  final groups = <String, List<_Src>>{};
  for (final e in out.entries) {
    if (!e.key.startsWith('car_')) continue;
    final key = e.key.replaceFirst(RegExp(r'_\d$'), '');
    groups.putIfAbsent(key, () => []).add(e.value);
  }
  for (final g in groups.values) {
    final u = g.map((s) => s.bounds).reduce((a, b) => a.expandToInclude(b));
    for (final s in g) {
      s.bounds = u;
    }
  }
  return out;
}

Future<Rect> _alphaBounds(ui.Image img) async {
  final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  final px = data.buffer.asUint8List();
  var minX = img.width, minY = img.height, maxX = -1, maxY = -1;
  for (var y = 0; y < img.height; y++) {
    for (var x = 0; x < img.width; x++) {
      if (px[(y * img.width + x) * 4 + 3] > 16) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }
  if (maxX < 0) return Rect.fromLTWH(0, 0, 1, 1);
  return Rect.fromLTRB(
    minX.toDouble(),
    minY.toDouble(),
    maxX + 1.0,
    maxY + 1.0,
  );
}

final _hq = Paint()
  ..filterQuality = FilterQuality.high
  ..isAntiAlias = true;

/// Draws [s] centred in a [bw]×[bh] box, keeping its proportions. Returns a
/// mapping from source pixels to box coordinates (for overlays).
Offset Function(Offset) _drawSrc(Canvas c, _Src s, double bw, double bh) {
  final b = s.bounds;
  final k = min(bw / b.width, bh / b.height);
  final w = b.width * k;
  final h = b.height * k;
  final dst = Rect.fromLTWH((bw - w) / 2, (bh - h) / 2, w, h);
  c.drawImageRect(s.image, b, dst, _hq);
  return (p) =>
      Offset(dst.left + (p.dx - b.left) * k, dst.top + (p.dy - b.top) * k);
}

double _srcScale(_Src s, double bw, double bh) =>
    min(bw / s.bounds.width, bh / s.bounds.height);

void _glow(Canvas c, Offset at, double r, Color color) {
  c.drawCircle(
    at,
    r,
    Paint()
      ..shader = ui.Gradient.radial(
        at,
        r,
        [
          color.withValues(alpha: 0.85),
          color.withValues(alpha: 0.35),
          color.withValues(alpha: 0),
        ],
        [0, 0.45, 1],
      ),
  );
  c.drawCircle(at, r * 0.22, Paint()..color = const Color(0xCCFFFFFF));
}

void _spark(Canvas c, Offset at, double r) {
  final rays = Paint()
    ..color = const Color(0xFFFFC857)
    ..strokeWidth = r * 0.16
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i < 8; i++) {
    final a = i * pi / 4 + 0.2;
    final len = i.isEven ? r : r * 0.6;
    c.drawLine(
      at + Offset(cos(a), sin(a)) * (r * 0.3),
      at + Offset(cos(a), sin(a)) * len,
      rays,
    );
  }
  c
    ..drawCircle(at, r * 0.42, Paint()..color = const Color(0xFFFF9F45))
    ..drawCircle(at, r * 0.24, Paint()..color = const Color(0xFFFFF4E0));
}

const _carLooks = {
  'pebble': CarLook(
    style: Style.compact,
    body: Color(0xFFFFC857),
    accent: Color(0xFFFF6B6B),
  ),
  'drifter': CarLook(
    style: Style.sports,
    body: Color(0xFF4ECDC4),
    accent: Color(0xFFFFF4E0),
  ),
  'bolt': CarLook(
    style: Style.muscle,
    body: Color(0xFFFF6B6B),
    accent: Color(0xFFFFF4E0),
  ),
  'brick': CarLook(
    style: Style.van,
    body: Color(0xFFA29BFE),
    accent: Color(0xFFFFF4E0),
  ),
};

typedef _Overlay =
    void Function(Canvas c, Offset Function(Offset) map, double k);

List<_Item> _items(Map<String, _Src> src, List<String> used) {
  const m = Tuning.spriteMargin;
  final items = <_Item>[];

  /// A car-shaped sprite: from art_src/[srcName] if present, else vector.
  void car(
    String name,
    double len,
    double wid,
    CarLook look, {
    String? srcName,
    _Overlay? overlay,
    int damage = 0,
    int frame = 0,
    int seed = 1,
  }) {
    final s = src[srcName ?? name];
    if (s != null) used.add(name);
    items.add(
      _Item(name, len + m * 2, wid + m * 2, (c) {
        c.translate(m, m);
        if (s == null) {
          drawCar(c, len, wid, look, damage: damage, frame: frame, seed: seed);
          return;
        }
        final map = _drawSrc(c, s, len, wid);
        overlay?.call(c, map, _srcScale(s, len, wid));
      }),
    );
  }

  void round(String name, double r, void Function(Canvas, double) f) {
    final s = src[name];
    if (s != null) used.add(name);
    items.add(
      _Item(name, r * 2 + m * 2, r * 2 + m * 2, (c) {
        c.translate(m, m);
        if (s == null) {
          f(c, r);
        } else {
          _drawSrc(c, s, r * 2, r * 2);
        }
      }),
    );
  }

  // Garage cars × 4 damage frames.
  for (final spec in Tuning.garage) {
    final look = _carLooks[spec.id]!;
    for (var d = 0; d < 4; d++) {
      car(
        'car_${spec.id}_$d',
        Tuning.carLength,
        Tuning.carWidth,
        look,
        damage: d,
        seed: spec.id.hashCode & 0xffff,
      );
    }
  }

  // Enemies.
  double len(EnemyType t) => Tuning.enemyTypes[t]!.length;
  double wid(EnemyType t) => Tuning.enemyTypes[t]!.width;
  car(
    'enemy_chaser',
    len(EnemyType.chaser),
    wid(EnemyType.chaser),
    const CarLook(
      style: Style.sedan,
      body: Color(0xFF6D7A99),
      roof: Color(0xFF56627F),
    ),
  );
  for (var f = 0; f < 2; f++) {
    final lit = f == 0 ? _policeRed : _policeBlue;
    final color = f == 0 ? const Color(0xFFFF4D5E) : const Color(0xFF4DA3FF);
    car(
      'enemy_police_$f',
      len(EnemyType.police),
      wid(EnemyType.police),
      const CarLook(style: Style.police, body: Color(0xFFFAFBFD)),
      srcName: 'enemy_police',
      overlay: (c, map, k) => _glow(c, map(lit), _policeGlowRadius * k, color),
      frame: f,
    );
  }
  car(
    'enemy_truck',
    len(EnemyType.truck),
    wid(EnemyType.truck),
    const CarLook(
      style: Style.truck,
      body: Color(0xFFC08552),
      accent: Color(0xFFE3C9A8),
    ),
  );
  car(
    'enemy_rammer',
    len(EnemyType.rammer),
    wid(EnemyType.rammer),
    const CarLook(
      style: Style.rammer,
      body: Color(0xFFD16BA5),
      accent: Color(0xFF2B2D42),
    ),
  );
  for (var f = 0; f < 2; f++) {
    car(
      'enemy_bomb_$f',
      len(EnemyType.bomb),
      wid(EnemyType.bomb),
      const CarLook(
        style: Style.bomb,
        body: Color(0xFF3D405B),
        roof: Color(0xFF4A4E69),
      ),
      srcName: 'enemy_bomb',
      overlay: f == 1
          ? (c, map, k) => _spark(c, map(_bombFuseTip), _sparkRadius * k)
          : null,
      frame: f,
    );
  }

  // Obstacles.
  round('obstacle_rock', Tuning.rockRadius, drawRock);
  round('obstacle_barrel', Tuning.barrelRadius, drawBarrel);
  round('obstacle_cone', Tuning.coneRadius, drawCone);
  round('obstacle_oil', Tuning.oilRadius, drawOil);

  // Pickups.
  round('pickup_coin', Tuning.pickupRadius, drawCoin);
  round('pickup_shield', Tuning.pickupRadius, drawShieldPickup);
  round('pickup_repair', Tuning.pickupRadius, drawRepairPickup);
  round('pickup_nitro', Tuning.pickupRadius, drawNitroPickup);
  round('pickup_magnet', Tuning.pickupRadius, drawMagnetPickup);
  return items;
}

/// Shelf packer, in logical units. Returns atlas (width, height).
(double, double) _pack(List<_Item> items, double width, double pad) {
  final sorted = [...items]..sort((a, b) => b.h.compareTo(a.h));
  var x = pad, y = pad, shelf = 0.0;
  for (final it in sorted) {
    if (x + it.w + pad > width) {
      x = pad;
      y += shelf + pad;
      shelf = 0;
    }
    it
      ..x = x
      ..y = y;
    x += it.w + pad;
    if (it.h > shelf) shelf = it.h;
  }
  return (width, (y + shelf + pad).ceilToDouble());
}

Future<void> _writePng(
  String path,
  int w,
  int h,
  void Function(Canvas) draw,
) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  draw(canvas);
  final img = await rec.endRecording().toImage(w, h);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  test('generate art', () async {
    Directory('assets/images').createSync(recursive: true);
    final src = await _loadSources();
    final used = <String>[];
    final items = _items(src, used);
    const pad = 2.0;
    final (aw, ah) = _pack(items, 512, pad);

    for (final scale in [2, 3]) {
      await _writePng(
        'assets/images/atlas_${scale}x.png',
        (aw * scale).ceil(),
        (ah * scale).ceil(),
        (c) {
          c.scale(scale.toDouble());
          for (final it in items) {
            c
              ..save()
              ..translate(it.x, it.y)
              ..clipRect(Rect.fromLTWH(0, 0, it.w, it.h))
              ..saveLayer(Rect.fromLTWH(0, 0, it.w, it.h), Paint());
            it.draw(c);
            c
              ..restore()
              ..restore();
          }
        },
      );
    }

    final frames = {
      for (final it in items) it.name: [it.x, it.y, it.w, it.h],
    };
    File('assets/images/atlas.json').writeAsStringSync(
      const JsonEncoder.withIndent(
        ' ',
      ).convert({'width': aw, 'height': ah, 'frames': frames}),
    );

    const tile = Tuning.groundTileSize;
    final grounds = {'desert': drawDesert, 'city': drawCity, 'snow': drawSnow};
    for (final MapEntry(key: name, value: draw) in grounds.entries) {
      final s = src['ground_$name'];
      if (s != null) used.add('ground_$name');
      for (final scale in [2, 3]) {
        await _writePng(
          'assets/images/ground_${name}_${scale}x.png',
          (tile * scale).round(),
          (tile * scale).round(),
          (c) {
            c
              ..scale(scale.toDouble())
              ..clipRect(const Rect.fromLTWH(0, 0, tile, tile));
            if (s == null) {
              draw(c, tile);
              return;
            }
            // Drawn 3×3 so filtering at the edges sees the wrapped
            // neighbours: keeps the downscaled tile seamless.
            final full = Rect.fromLTWH(
              0,
              0,
              s.image.width.toDouble(),
              s.image.height.toDouble(),
            );
            for (var dy = -1; dy <= 1; dy++) {
              for (var dx = -1; dx <= 1; dx++) {
                c.drawImageRect(
                  s.image,
                  full,
                  Rect.fromLTWH(dx * tile, dy * tile, tile, tile),
                  _hq,
                );
              }
            }
          },
        );
      }
    }

    // ignore: avoid_print
    print(
      'From art_src: ${used.length} sprites/tiles; vector fallback for '
      '${items.length + grounds.length - used.length}.',
    );

    // Preview: atlas at 3x over a checkerboard (not shipped to the game).
    final atlas3 = await _decode('assets/images/atlas_3x.png');
    await _writePng('tool/art/preview_atlas.png', atlas3.width, atlas3.height, (
      c,
    ) {
      const sq = 24.0;
      for (var y = 0.0; y < atlas3.height; y += sq) {
        for (var x = 0.0; x < atlas3.width; x += sq) {
          final dark = ((x + y) / sq).round().isEven;
          c.drawRect(
            Rect.fromLTWH(x, y, sq, sq),
            Paint()
              ..color = dark
                  ? const Color(0xFF8E9AAF)
                  : const Color(0xFFB8C2D3),
          );
        }
      }
      c.drawImage(atlas3, Offset.zero, Paint());
    });
  });
}

Future<ui.Image> _decode(String path) =>
    _decodeBytes(File(path).readAsBytesSync());

Future<ui.Image> _decodeBytes(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  return (await codec.getNextFrame()).image;
}
