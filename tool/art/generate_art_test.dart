// Renders all game art from the vector code in tool/art/ to PNGs.
//
//   flutter test tool/art/generate_art_test.dart
//
// Writes, under assets/images/:
//   atlas_2x.png, atlas_3x.png  sprite atlas at 2x / 3x pixel density
//   atlas.json                  frame rects in logical units (× scale = px)
//   ground_<arena>_<n>x.png     seamless ground tiles
//   preview_atlas.png           atlas on a checkerboard, for eyeballing
//
// It lives under tool/ so a plain `flutter test` doesn't run it.
import 'dart:convert';
import 'dart:io';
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

List<_Item> _items() {
  const m = Tuning.spriteMargin;
  final items = <_Item>[];

  void car(
    String name,
    double len,
    double wid,
    CarLook look, {
    int damage = 0,
    int frame = 0,
    int seed = 1,
  }) {
    items.add(
      _Item(name, len + m * 2, wid + m * 2, (c) {
        c.translate(m, m);
        drawCar(c, len, wid, look, damage: damage, frame: frame, seed: seed);
      }),
    );
  }

  void round(String name, double r, void Function(Canvas, double) f) {
    items.add(
      _Item(name, r * 2 + m * 2, r * 2 + m * 2, (c) {
        c.translate(m, m);
        f(c, r);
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
    car(
      'enemy_police_$f',
      len(EnemyType.police),
      wid(EnemyType.police),
      const CarLook(style: Style.police, body: Color(0xFFFAFBFD)),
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
    final items = _items();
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
      for (final scale in [2, 3]) {
        await _writePng(
          'assets/images/ground_${name}_${scale}x.png',
          (tile * scale).round(),
          (tile * scale).round(),
          (c) {
            c
              ..scale(scale.toDouble())
              ..clipRect(const Rect.fromLTWH(0, 0, tile, tile));
            draw(c, tile);
          },
        );
      }
    }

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

Future<ui.Image> _decode(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  return (await codec.getNextFrame()).image;
}
