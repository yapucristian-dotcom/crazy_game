import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';

import '../config/game_config.dart';

/// Cielo pegado a la pantalla, o un fondo que se mueve más lento que el suelo.
class CapaParallax extends SpriteComponent with HasGameReference<FlameGame> {
  CapaParallax({
    required Sprite sprite,
    required this.factor,
    required Vector2 tamano,
  }) : super(
          sprite: sprite,
          size: tamano,
          anchor: Anchor.topLeft,
          priority: factor <= 0 ? -3 : -1,
        ) {
    paint.filterQuality = FilterQuality.none;
  }

  /// 0 = fijo en la vista. Entre 0 y 1 = se retrasa respecto a la cámara.
  final double factor;

  @override
  void update(double dt) {
    super.update(dt);
    final cam = game.camera.viewfinder;
    final zoom = cam.zoom == 0 ? 1.0 : cam.zoom;
    if (factor <= 0) {
      final viewW = GameConfig.viewWidth / zoom;
      final viewH = GameConfig.viewHeight / zoom;
      size.setValues(viewW, viewH);
      position.setValues(cam.position.x - viewW / 2, cam.position.y - viewH / 2);
      return;
    }
    position.setValues(cam.position.x * (1 - factor), cam.position.y * (1 - factor) * 0.25);
  }
}
