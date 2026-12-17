import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/retro_theme.dart';
import '../core/session/game_session.dart';

/// Explosión de 6 frames, centrada en el impacto y escalada al radio.
class ExplosionComponent extends PositionComponent {
  ExplosionComponent({
    required this.session,
    required this.frames,
  }) : super(
          anchor: Anchor.center,
          priority: 5,
        );

  final GameSession session;
  final List<Sprite> frames;
  final Paint _paint = RetroTheme.pixelPaint();

  @override
  void update(double dt) {
    super.update(dt);
    final explosion = session.state.explosion;
    if (explosion == null) {
      position.setValues(-400, -400);
      return;
    }
    position.setValues(explosion.x, explosion.y);
    final lado = explosion.radius * 2;
    size.setValues(lado, lado);
  }

  @override
  void render(Canvas canvas) {
    final explosion = session.state.explosion;
    if (explosion == null || frames.isEmpty) {
      return;
    }
    final index = (explosion.progress * frames.length).floor().clamp(0, frames.length - 1);
    frames[index].render(
      canvas,
      position: Vector2.zero(),
      size: size,
      anchor: Anchor.center,
      overridePaint: _paint,
    );
  }
}
