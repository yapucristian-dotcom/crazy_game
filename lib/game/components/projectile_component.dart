import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/retro_theme.dart';
import '../assets/game_assets.dart';
import '../core/session/game_session.dart';

/// Dibuja cada proyectil en vuelo con la hoja de su mobile.
class ProjectileComponent extends Component {
  ProjectileComponent({
    required this.session,
    required this.hojas,
  }) : super(priority: 4);

  final GameSession session;
  final Map<String, List<Sprite>> hojas;
  final Paint _paint = RetroTheme.pixelPaint();

  @override
  void render(Canvas canvas) {
    for (final tiro in session.state.enVuelo) {
      final dueno = session.state.tryPlayerById(tiro.owner);
      final id = dueno?.mobile ?? 'ovillotanque';
      final hoja = hojas[id] ?? hojas['ovillotanque'];
      if (hoja == null || hoja.isEmpty) {
        continue;
      }
      final frame = hoja[(tiro.shot - 1).clamp(0, hoja.length - 1)];
      canvas.save();
      canvas.translate(tiro.x, tiro.y);
      canvas.rotate(math.atan2(tiro.vy, tiro.vx));
      frame.render(
        canvas,
        position: Vector2(-GameAssets.proyectilFrame / 2, -GameAssets.proyectilFrame / 2),
        size: Vector2.all(GameAssets.proyectilFrame),
        overridePaint: _paint,
      );
      canvas.restore();
    }
  }
}
