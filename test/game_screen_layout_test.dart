import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/session/local_game_session.dart';
import 'package:crazy_game/widgets/game_controls.dart';
import 'package:crazy_game/widgets/game_hud.dart';

void main() {
  testWidgets('En vertical el HUD queda arriba y los controles abajo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final session = LocalGameSession(openingPlayer: PlayerId.player1);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              GameHud(state: session.state, onBack: () {}),
              const Expanded(child: ColoredBox(color: Colors.lightBlue)),
              GameControls(
                enabled: true,
                onMoveHold: (_) {},
                onAimHold: (_) {},
                onFire: () {},
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(GameHud), findsOneWidget);
    expect(find.byType(GameControls), findsOneWidget);
    expect(find.text('DISPARAR'), findsOneWidget);
    expect(find.textContaining('TURNO'), findsOneWidget);

    final hudBottom = tester.getBottomLeft(find.byType(GameHud)).dy;
    final controlsTop = tester.getTopLeft(find.byType(GameControls)).dy;
    expect(hudBottom, lessThan(controlsTop));
  });
}
