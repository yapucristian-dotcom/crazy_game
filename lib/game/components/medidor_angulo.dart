import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../core/models/mobile_catalogo.dart';
import '../core/models/turn_phase.dart';
import '../core/session/game_session.dart';

/// Grados del cañón, pegados al mobile que tiene el turno.
class MedidorAngulo extends PositionComponent {
  MedidorAngulo({required this.session})
      : super(anchor: Anchor.bottomCenter, priority: 6);

  /// El ancla queda un poco encima del gato; la placa sube otros 16 px.
  static const double altoAncla = 18;
  static const double altoPlaca = 16;

  static double techo(double playerY) => playerY - altoAncla - altoPlaca;

  final GameSession session;

  @override
  void update(double dt) {
    super.update(dt);
    final state = session.state;
    if (state.phase != TurnPhase.idleTurn) {
      return;
    }
    final jugador = state.activePlayer;
    position.setValues(jugador.x, jugador.y - altoAncla);
  }

  @override
  void render(Canvas canvas) {
    final state = session.state;
    if (state.phase != TurnPhase.idleTurn) {
      return;
    }
    final jugador = state.activePlayer;
    if (!jugador.isAlive) {
      return;
    }
    final etiqueta = '${CatalogoMobiles.anguloUniversal(jugador).round()}°';
    final texto = TextPainter(
      text: TextSpan(
        text: etiqueta,
        style: const TextStyle(
          color: Color(0xFF171A3D),
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final ancho = texto.width + 10;
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, -8), width: ancho, height: 16),
      const Radius.circular(8),
    );
    canvas.drawRRect(rect, Paint()..color = const Color(0xFFFFF3E3));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = const Color(0xFFFF6A00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    texto.paint(canvas, Offset(-texto.width / 2, -8 - texto.height / 2));
  }
}
