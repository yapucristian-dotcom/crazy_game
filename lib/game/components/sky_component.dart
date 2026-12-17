import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/retro_theme.dart';
import '../config/game_config.dart';

/// Cielo del mapa Crazy: azul claro de arriba a abajo, sin decorado.
class SkyComponent extends PositionComponent {
  SkyComponent()
      : super(
          size: Vector2(
            GameConfig.worldWidth.toDouble(),
            GameConfig.worldHeight.toDouble(),
          ),
          anchor: Anchor.topLeft,
          priority: -2,
        );

  Picture? _cache;

  @override
  Future<void> onLoad() async {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = Gradient.linear(
          Offset.zero,
          Offset(0, size.y),
          const [RetroColors.skyCleanTop, RetroColors.skyCleanBottom],
        ),
    );
    _cache = recorder.endRecording();
  }

  @override
  void render(Canvas canvas) {
    final cache = _cache;
    if (cache != null) {
      canvas.drawPicture(cache);
    }
  }

  @override
  void onRemove() {
    _cache?.dispose();
    _cache = null;
    super.onRemove();
  }
}
