import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/models/turn_phase.dart';
import 'package:crazy_game/game/core/session/local_game_session.dart';
import 'package:crazy_game/widgets/game_over_banner.dart';

void main() {
  testWidgets('El banner muestra el ganador y permite jugar de nuevo', (
    tester,
  ) async {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.state.phase = TurnPhase.gameOver;
    session.state.winner = PlayerId.player1;

    var restarted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameOverBanner(
            state: session.state,
            onPlayAgain: () => restarted = true,
          ),
        ),
      ),
    );

    expect(find.text('PARTIDA TERMINADA'), findsOneWidget);
    expect(find.text('¡JUGADOR 1 GANA!'), findsOneWidget);
    expect(find.text('JUGAR NUEVAMENTE'), findsOneWidget);

    await tester.tap(find.text('JUGAR NUEVAMENTE'));
    expect(restarted, isTrue);
  });

  testWidgets('Si no hay ganador el banner muestra empate', (tester) async {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.state.phase = TurnPhase.gameOver;
    session.state.winner = null;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameOverBanner(
            state: session.state,
            onPlayAgain: () {},
          ),
        ),
      ),
    );

    expect(find.text('¡EMPATE!'), findsOneWidget);
  });

  testWidgets('Con onBackToMenu el banner ofrece volver al menú', (
    tester,
  ) async {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.state.phase = TurnPhase.gameOver;
    session.state.winner = PlayerId.player2;

    var back = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameOverBanner(
            state: session.state,
            onPlayAgain: () {},
            onBackToMenu: () => back = true,
          ),
        ),
      ),
    );

    expect(find.text('La gata rosa se queda en pie.'), findsOneWidget);
    expect(find.text('MENÚ'), findsOneWidget);

    await tester.tap(find.text('MENÚ'));
    expect(back, isTrue);
  });
}
