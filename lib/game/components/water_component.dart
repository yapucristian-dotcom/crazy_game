import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/retro_theme.dart';
import '../config/game_config.dart';

/// Mar plano detrás de la isla. Solo se ve en el valle.
class WaterComponent extends PositionComponent {
  WaterComponent()
      : super(
          size: Vector2(
            GameConfig.worldWidth.toDouble(),
            GameConfig.worldHeight.toDouble(),
          ),
          anchor: Anchor.topLeft,
          priority: -1,
        );

  static const double _waterTop = 274;

  final Paint _body = Paint();
  final Paint _orilla = Paint()..color = const Color(0x88FFFFFF);

  @override
  void onMount() {
    super.onMount();
    _body.shader = Gradient.linear(
      const Offset(0, _waterTop),
      Offset(0, size.y),
      const [RetroColors.waterCleanTop, RetroColors.waterCleanBottom],
    );
  }

  @override
  void render(Canvas canvas) {
    final alto = size.y - _waterTop;
    if (alto <= 0) {
      return;
    }
    canvas.drawRect(Rect.fromLTWH(0, _waterTop, size.x, alto), _body);
    canvas.drawRect(Rect.fromLTWH(0, _waterTop, size.x, 2), _orilla);
  }
}
