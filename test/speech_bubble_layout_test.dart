import 'package:crazy_game/game/components/medidor_angulo.dart';
import 'package:crazy_game/game/components/speech_bubble_component.dart';
import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('En el turno la nube queda encima del ángulo', () {
    final jugador = PlayerState(
      id: PlayerId.player1,
      x: 200,
      y: 180,
      hp: 1000,
      angleRad: 0.8,
      facing: 1,
    );

    final normal = SpeechBubbleComponent.ancla(jugador, sobreAngulo: false);
    final turno = SpeechBubbleComponent.ancla(jugador, sobreAngulo: true);

    expect(normal.dy, jugador.y - 18);
    expect(turno.dy, lessThan(MedidorAngulo.techo(jugador.y)));
    expect(turno.dy, lessThan(normal.dy));
  });
}
