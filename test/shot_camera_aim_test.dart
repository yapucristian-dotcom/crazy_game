import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/config/game_config.dart';
import 'package:crazy_game/game/core/aim/shot_camera_aim.dart';
import 'package:crazy_game/game/core/events/game_event.dart';
import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/models/turn_phase.dart';
import 'package:crazy_game/game/core/session/local_game_session.dart';

void main() {
  test('En el turno la cámara sigue al jugador activo', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final target = ShotCameraAim.lookTarget(session.state);

    expect(target.x, session.state.player1.x);
    expect(target.y, session.state.player1.y);
  });

  test('En vuelo la cámara sigue al proyectil', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    for (var i = 0; i < 12; i++) {
      session.apply(const AdjustAngle(playerId: PlayerId.player1, deltaDeg: 1));
    }
    session.apply(const Fire(playerId: PlayerId.player1));
    for (var i = 0; i < 8; i++) {
      session.apply(const Tick());
    }

    expect(session.state.phase, TurnPhase.projectileFlight);
    final shot = session.state.projectile!;
    final target = ShotCameraAim.lookTarget(session.state);
    expect(target.x, closeTo(shot.x, 0.01));
    expect(target.y, closeTo(shot.y, 0.01));

    final dibujada = ShotCameraAim.lookTarget(
      session.state,
      balaX: shot.x + 12,
      balaY: shot.y - 4,
    );
    expect(dibujada.x, closeTo(shot.x + 12, 0.01));
    expect(dibujada.y, closeTo(shot.y - 4, 0.01));
  });

  test('Al explotar la cámara mira el impacto y luego al siguiente turno', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.apply(const Fire(playerId: PlayerId.player1));
    for (var i = 0; i < 400; i++) {
      session.apply(const Tick());
      if (session.state.phase == TurnPhase.explosion) {
        break;
      }
    }

    expect(session.state.phase, TurnPhase.explosion);
    final boom = session.state.explosion!;
    final during = ShotCameraAim.lookTarget(session.state);
    expect(during.x, closeTo(boom.x, 0.01));

    while (session.state.phase == TurnPhase.explosion ||
        session.state.phase == TurnPhase.aftermath ||
        session.state.phase == TurnPhase.checkWinner) {
      session.apply(const Tick());
    }

    expect(session.state.phase, TurnPhase.idleTurn);
    expect(session.state.activePlayerId, PlayerId.player2);
    final after = ShotCameraAim.lookTarget(session.state);
    expect(after.x, session.state.player2.x);
  });

  test('El encuadre no sale del mundo y es más estrecho que el mapa', () {
    expect(ShotCameraAim.clampX(-10), ShotCameraAim.minX());
    expect(ShotCameraAim.clampX(9999), ShotCameraAim.maxX());
    expect(ShotCameraAim.clampY(-10), ShotCameraAim.minY());
    expect(ShotCameraAim.clampY(9999), ShotCameraAim.maxY());
    expect(ShotCameraAim.minX(), greaterThan(0));
    expect(ShotCameraAim.maxX(), lessThan(GameConfig.worldWidth.toDouble()));
    expect(
      ShotCameraAim.clampX(0, GameConfig.minZoom),
      greaterThanOrEqualTo(0),
    );
    expect(
      GameConfig.worldWidth,
      greaterThan(GameConfig.viewWidth),
    );
  });
}
