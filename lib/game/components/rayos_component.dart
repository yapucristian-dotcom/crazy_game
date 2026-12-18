import 'dart:ui';

import 'package:flame/components.dart';

import '../assets/game_assets.dart';
import '../core/session/game_session.dart';

/// Rayos verticales del Michi-Sat. El daño ya está aplicado; esto solo pinta.
class RayosComponent extends Component {
  RayosComponent({required this.session}) : super(priority: 6);

  final GameSession session;
  final Paint _paint = Paint()..filterQuality = FilterQuality.none;

  Image? get _hoja {
    final juego = findGame();
    if (juego == null || !juego.images.containsKey(GameAssets.rayosGatelite)) {
      return null;
    }
    return juego.images.fromCache(GameAssets.rayosGatelite);
  }

  @override
  void render(Canvas canvas) {
    final boom = session.state.explosion;
    final hoja = _hoja;
    if (boom == null || boom.rayos <= 0 || hoja == null) {
      return;
    }
    final columna = switch (boom.rayos) {
      1 => 0,
      3 => 1,
      _ => 2,
    };
    final fila = (boom.progress * 4).floor().clamp(0, 3);
    canvas.drawImageRect(
      hoja,
      Rect.fromLTWH(
        columna * GameAssets.rayoCeldaAncho,
        fila * GameAssets.rayoCeldaAlto,
        GameAssets.rayoCeldaAncho,
        GameAssets.rayoCeldaAlto,
      ),
      Rect.fromLTWH(
        boom.x - GameAssets.rayoImpactoX,
        boom.y - GameAssets.rayoImpactoY,
        GameAssets.rayoCeldaAncho,
        GameAssets.rayoCeldaAlto,
      ),
      _paint,
    );
  }
}
