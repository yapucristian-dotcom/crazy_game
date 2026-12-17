import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/core/events/game_event.dart';
import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/session/local_game_session.dart';
import 'package:crazy_game/widgets/game_hud.dart';
import 'package:crazy_game/widgets/game_match_overlay.dart';

void main() {
  testWidgets('El HUD muestra turno y ángulo, no barras de vida', (tester) async {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameHud(state: session.state, onBack: () {}),
        ),
      ),
    );

    expect(find.text('Salir'), findsOneWidget);
    expect(find.text('CRAZYCAT'), findsOneWidget);
    expect(find.text('JUGADOR 1'), findsNothing);
    expect(find.text('JUGADOR 2'), findsNothing);
    expect(find.text('100'), findsNothing);
    expect(find.text('Viento'), findsOneWidget);
    expect(session.state.activePlayerId, PlayerId.player1);
  });

  testWidgets('El botón de silencio se ve y cambia de icono', (tester) async {
    var muted = false;
    final session = LocalGameSession(openingPlayer: PlayerId.player1);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return GameHud(
                state: session.state,
                muted: muted,
                onToggleMute: () => setState(() => muted = !muted),
                onBack: () {},
              );
            },
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    await tester.pump();
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
  });

  testWidgets('El historial de chat y la lista de jugadores se ven', (
    tester,
  ) async {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.apply(const Say(playerId: PlayerId.player1, text: 'Hola'));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              GameChatLog(state: session.state),
              GameRoster(state: session.state),
            ],
          ),
        ),
      ),
    );

    expect(find.textContaining('Hola'), findsOneWidget);
    expect(find.text('50s'), findsOneWidget);
    expect(find.text('J1'), findsOneWidget);
    expect(find.text('J2'), findsOneWidget);
  });
}
