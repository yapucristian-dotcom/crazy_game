import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/sprite.dart';

import '../../theme/retro_theme.dart';
import '../assets/game_assets.dart';
import '../core/session/game_session.dart';

/// Bala pixel. Solo lee [GameSession.state.projectile].
class ProjectileComponent extends PositionComponent {
  ProjectileComponent({
    required this.session,
    required List<Sprite> frames,
  })  : spin = SpriteAnimation.spriteList(
          frames,
          stepTime: GameAssets.projectileStepTime,
        ).createTicker(),
        super(
          size: Vector2.all(GameAssets.projectileDisplaySize),
          anchor: Anchor.center,
          priority: 3,
        );

  final GameSession session;
  final SpriteAnimationTicker spin;

  final Paint _paint = RetroTheme.pixelPaint();

  @override
  void update(double dt) {
    super.update(dt);
    final projectile = session.state.projectile;
    if (projectile == null) {
      position.setValues(-100, -100);
      spin.reset();
      return;
    }
    spin.update(dt);
    position.setValues(projectile.x, projectile.y);
  }

  @override
  void render(Canvas canvas) {
    if (session.state.projectile == null) {
      return;
    }
    spin.getSprite().render(
      canvas,
      position: Vector2.zero(),
          size: size,
      overridePaint: _paint,
        );
  }
}
