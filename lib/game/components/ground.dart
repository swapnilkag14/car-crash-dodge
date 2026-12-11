import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';

import '../art/art_atlas.dart';
import '../config/tuning.dart';

/// Endless arena floor: the arena's seamless texture repeated with an image
/// shader, drawn in one call over whatever the camera can see.
class Ground extends Component {
  Ground(this.camera, this.atlas) : super(priority: -100);

  final CameraComponent camera;
  final ArtAtlas atlas;
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  void setArena(ArenaId id) {
    // Texture pixels → logical units.
    final s = 1 / atlas.scale;
    _paint.shader = ImageShader(
      atlas.ground(id),
      TileMode.repeated,
      TileMode.repeated,
      Float64List.fromList([s, 0, 0, 0, 0, s, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
    );
  }

  @override
  void render(Canvas canvas) {
    if (_paint.shader == null) return;
    canvas.drawRect(camera.visibleWorldRect, _paint);
  }
}
