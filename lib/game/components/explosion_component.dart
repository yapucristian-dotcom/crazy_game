import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/retro_theme.dart';
import '../assets/game_assets.dart';
import '../core/session/game_session.dart';

/// Explosión pixel. Solo pinta [GameSession.state.explosion].
class ExplosionComponent extends PositionComponent {
  ExplosionComponent({
    required this.session,
    required this.frames,
  }) : super(
          size: Vector2.all(GameAssets.explosionDisplaySize),
          anchor: Anchor.center,
          priority: 4,
        );

  final GameSession session;
  final List<Sprite> frames;

  final Paint _paint = RetroTheme.pixelPaint();

  @override
  void update(double dt) {
    super.update(dt);
    final explosion = session.state.explosion;
    if (explosion == null) {
      position.setValues(-200, -200);
      return;
    }
    position.setValues(explosion.x, explosion.y);
  }

  @override
  void render(Canvas canvas) {
    final explosion = session.state.explosion;
    if (explosion == null || frames.isEmpty) {
      return;
    }
    final index = (explosion.progress * frames.length)
        .floor()
        .clamp(0, frames.length - 1);
    frames[index].render(
      canvas,
      position: Vector2.zero(),
      size: size,
      overridePaint: _paint,
    );
  }
}
