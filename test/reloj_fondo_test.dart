import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/session/local_game_session.dart';
import 'package:crazy_game/game/crazy_game.dart';

void main() {
  test('Minimizar enciende el reloj del anfitrion y al volver se apaga', () {
    final sesion = LocalGameSession(openingPlayer: PlayerId.player1);
    final juego = CrazyGame(session: sesion, seguirEnFondo: true);
    final antes = sesion.state.tick;

    juego.lifecycleStateChange(AppLifecycleState.paused);
    expect(juego.relojFondoActivo, isTrue);
    juego.avanzarEnFondo(const Duration(milliseconds: 100));
    expect(sesion.state.tick, greaterThan(antes + 4));

    juego.lifecycleStateChange(AppLifecycleState.resumed);
    expect(juego.relojFondoActivo, isFalse);
  });

  test('Quien no simula la partida no enciende el reloj de fondo', () {
    final sesion = LocalGameSession(openingPlayer: PlayerId.player1);
    final juego = CrazyGame(session: sesion);

    juego.lifecycleStateChange(AppLifecycleState.paused);

    expect(juego.relojFondoActivo, isFalse);
    expect(sesion.state.tick, 0);
  });

  test('Al salir de la partida el reloj de fondo se apaga', () {
    final sesion = LocalGameSession(openingPlayer: PlayerId.player1);
    final juego = CrazyGame(session: sesion, seguirEnFondo: true);

    juego.lifecycleStateChange(AppLifecycleState.paused);
    expect(juego.relojFondoActivo, isTrue);

    juego.detener();
    expect(juego.relojFondoActivo, isFalse);
  });
}
