import 'dart:convert';
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../config/tuning.dart';

/// The sprite atlas and ground textures produced by tool/art/.
///
/// Picks the 2x or 3x set for the device. Frame rects in atlas.json are in
/// logical units (the size the sprite is drawn in the world) and are
/// multiplied by [scale] to find pixels.
class ArtAtlas {
  ArtAtlas._(this.scale, this._image, this._frames, this._ground);

  final double scale;
  final Image _image;
  final Map<String, Rect> _frames;
  final Map<ArenaId, Image> _ground;
  final Map<String, Sprite> _sprites = {};

  /// Smooth sampling: sprites are drawn slightly smaller than their texels.
  static final Paint spritePaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;

  static Future<ArtAtlas> load(Images images, double devicePixelRatio) async {
    final scale = devicePixelRatio > Tuning.art3xThreshold ? 3.0 : 2.0;
    final s = scale.round();
    final json =
        jsonDecode(await rootBundle.loadString('assets/images/atlas.json'))
            as Map<String, dynamic>;
    final frames = <String, Rect>{
      for (final e in (json['frames'] as Map<String, dynamic>).entries)
        e.key: _rect(e.value as List<dynamic>),
    };
    final image = await images.load('atlas_${s}x.png');
    final ground = <ArenaId, Image>{
      for (final a in ArenaId.values)
        a: await images.load('ground_${a.name}_${s}x.png'),
    };
    return ArtAtlas._(scale, image, frames, ground);
  }

  static Rect _rect(List<dynamic> v) => Rect.fromLTWH(
    (v[0] as num).toDouble(),
    (v[1] as num).toDouble(),
    (v[2] as num).toDouble(),
    (v[3] as num).toDouble(),
  );

  /// The atlas image (for Flutter widgets like the garage preview).
  Image get image => _image;

  /// Source rect of [name] in atlas pixels.
  Rect pixelRect(String name) {
    final r = _frames[name]!;
    return Rect.fromLTWH(
      r.left * scale,
      r.top * scale,
      r.width * scale,
      r.height * scale,
    );
  }

  Sprite sprite(String name) => _sprites.putIfAbsent(name, () {
    final r = pixelRect(name);
    return Sprite(
      _image,
      srcPosition: Vector2(r.left, r.top),
      srcSize: Vector2(r.width, r.height),
    )..paint = spritePaint;
  });

  Image ground(ArenaId id) => _ground[id]!;
}

/// Draws a sprite that has [Tuning.spriteMargin] of padding around a body of
/// [bodySize], so the body lines up with the component's own box.
class MarginSpriteRenderer {
  MarginSpriteRenderer(Vector2 bodySize)
    : _pos = Vector2.all(-Tuning.spriteMargin),
      _size = bodySize + Vector2.all(Tuning.spriteMargin * 2);

  final Vector2 _pos;
  final Vector2 _size;

  void render(Canvas canvas, Sprite sprite, {Paint? paint}) =>
      sprite.render(canvas, position: _pos, size: _size, overridePaint: paint);
}
