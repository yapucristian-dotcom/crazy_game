import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/core/models/game_state.dart';
import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/models/terrain_mask.dart';
import 'package:crazy_game/game/core/models/turn_phase.dart';
import 'package:crazy_game/game/core/session/snapshot_game_session.dart';

const _rival = PlayerId.player5;

SnapshotGameSession _sesionInvitado() => SnapshotGameSession(
      seats: const [
        MatchSeat(id: PlayerId.player1, team: 0),
        MatchSeat(id: _rival, team: 1),
      ],
      localPlayerId: _rival,
    );

/// Estado del anfitrion con [cuantos] crateres, como si hubiera habido esas
/// explosiones a lo largo de la partida.
GameState _estadoAnfitrion(int cuantos) {
  final estado = GameState(
    phase: TurnPhase.idleTurn,
    activePlayerId: PlayerId.player1,
    players: [
      PlayerState(id: PlayerId.player1, x: 100, y: 100, hp: 100, angleRad: 0.7, facing: 1),
      PlayerState(id: _rival, x: 700, y: 100, hp: 100, angleRad: 2.4, facing: -1),
    ],
    terrain: TerrainMask.flatGround(width: 900, height: 500, groundTopY: 300),
  );
  for (var i = 0; i < cuantos; i++) {
    estado.carves.add(TerrainCarve(x: 100.0 + i * 5, y: 300, r: 30));
  }

  return estado;
}

void main() {
  test('El snapshot de cada ciclo no crece aunque la partida se alargue', () {
    final corta = _estadoAnfitrion(3).toDeltaSnapshot();
    final larga = _estadoAnfitrion(300).toDeltaSnapshot();

    expect((corta['carves'] as List).length, 3);
    expect(
      (larga['carves'] as List).length,
      GameState.carvesPorSnapshot,
      reason: 'solo debe viajar la cola, no el historial entero',
    );
    expect(larga['carveBase'], 300 - GameState.carvesPorSnapshot);
    expect(larga['carveTotal'], 300);
  });

  test('El snapshot completo si lleva todos los crateres', () {
    final completo = _estadoAnfitrion(300).toSnapshot();

    expect((completo['carves'] as List).length, 300);
    expect(completo['carveBase'], 0);
  });

  test('El invitado reconstruye el terreno recibiendo solo las colas', () {
    final anfitrion = _estadoAnfitrion(0);
    final invitado = _sesionInvitado();

    // Cuarenta explosiones, mandando en cada una solo la cola del snapshot.
    for (var i = 0; i < 40; i++) {
      anfitrion.carves.add(TerrainCarve(x: 120.0 + i * 15, y: 300, r: 28));
      invitado.ingestSnapshot(anfitrion.toDeltaSnapshot());
    }

    expect(invitado.state.carves.length, 40);
    expect(invitado.necesitaEstadoCompleto, isFalse);
    for (var i = 0; i < 40; i++) {
      expect(invitado.state.carves[i].x, anfitrion.carves[i].x);
    }
  });

  test('No se aplica dos veces el mismo cratere si se repite el snapshot', () {
    final anfitrion = _estadoAnfitrion(5);
    final invitado = _sesionInvitado();

    invitado.ingestSnapshot(anfitrion.toDeltaSnapshot());
    invitado.ingestSnapshot(anfitrion.toDeltaSnapshot());
    invitado.ingestSnapshot(anfitrion.toDeltaSnapshot());

    expect(invitado.state.carves.length, 5);
  });

  test('Si se pierde una tanda de crateres se pide el estado completo', () {
    final anfitrion = _estadoAnfitrion(2);
    final invitado = _sesionInvitado();
    invitado.ingestSnapshot(anfitrion.toDeltaSnapshot());
    expect(invitado.necesitaEstadoCompleto, isFalse);

    // El invitado se queda sin cobertura y se pierde mas explosiones de las
    // que caben en una cola.
    for (var i = 0; i < GameState.carvesPorSnapshot + 6; i++) {
      anfitrion.carves.add(TerrainCarve(x: 200.0 + i * 9, y: 300, r: 26));
    }
    invitado.ingestSnapshot(anfitrion.toDeltaSnapshot());

    expect(invitado.necesitaEstadoCompleto, isTrue);
    expect(
      invitado.state.carves.length,
      2,
      reason: 'no debe aplicar crateres sueltos que dejarian huecos',
    );

    // El snapshot completo lo devuelve a la normalidad.
    invitado.ingestSnapshot(anfitrion.toSnapshot());

    expect(invitado.necesitaEstadoCompleto, isFalse);
    expect(invitado.state.carves.length, anfitrion.carves.length);
  });

  test('Un snapshot de partida nueva descarta el reloj de la ronda anterior', () {
    final invitado = _sesionInvitado();
    final vieja = _estadoAnfitrion(40)
      ..tick = 8000
      ..phase = TurnPhase.gameOver;
    invitado.ingestSnapshot(vieja.toSnapshot());
    expect(invitado.state.tick, 8000);
    expect(invitado.state.carves.length, 40);

    final nueva = _estadoAnfitrion(0)..tick = 12;
    invitado.ingestSnapshot(nueva.toSnapshot());

    expect(invitado.state.tick, 12);
    expect(invitado.state.carves.length, 0);
    expect(invitado.sueloPendiente, isTrue);
  });

  test('Un snapshot de la partida anterior no pisa la ronda nueva', () {
    final invitado = SnapshotGameSession(
      seats: const [
        MatchSeat(id: PlayerId.player1, team: 0),
        MatchSeat(id: _rival, team: 1),
      ],
      localPlayerId: _rival,
      semillaEsperada: 22,
    );
    final vieja = _estadoAnfitrion(40)
      ..tick = 8000
      ..semilla = 7;
    invitado.ingestSnapshot(vieja.toSnapshot());
    expect(invitado.state.tick, 0);
    expect(invitado.state.carves, isEmpty);

    final nueva = _estadoAnfitrion(0)
      ..tick = 400
      ..semilla = 22;
    invitado.ingestSnapshot(nueva.toSnapshot());
    expect(invitado.state.tick, 400);
    expect(invitado.state.carves, isEmpty);

    invitado.ingestSnapshot(vieja.toSnapshot());
    expect(invitado.state.tick, 400);
    expect(invitado.state.semilla, 22);
  });

  test('Un estado completo atrasado cierra el hueco sin retrasar el reloj', () {
    final anfitrion = _estadoAnfitrion(2)..tick = 100;
    final invitado = _sesionInvitado();
    invitado.ingestSnapshot(anfitrion.toDeltaSnapshot());

    for (var i = 0; i < GameState.carvesPorSnapshot + 6; i++) {
      anfitrion.carves.add(TerrainCarve(x: 200.0 + i * 9, y: 300, r: 26));
    }
    anfitrion.tick = 200;
    invitado.ingestSnapshot(anfitrion.toDeltaSnapshot());

    expect(invitado.necesitaEstadoCompleto, isTrue);
    expect(invitado.state.carves.length, 2);
    expect(invitado.state.tick, 200);

    final completo = anfitrion.toSnapshot();
    completo['tick'] = 180;
    invitado.ingestSnapshot(completo);

    expect(invitado.necesitaEstadoCompleto, isFalse);
    expect(invitado.state.carves.length, anfitrion.carves.length);
    expect(invitado.state.tick, 200);
  });

  test('Un estado completo mas corto no da el hueco por cerrado', () {
    final anfitrion = _estadoAnfitrion(2)..tick = 100;
    final invitado = _sesionInvitado();
    invitado.ingestSnapshot(anfitrion.toDeltaSnapshot());

    for (var i = 0; i < GameState.carvesPorSnapshot + 6; i++) {
      anfitrion.carves.add(TerrainCarve(x: 200.0 + i * 9, y: 300, r: 26));
    }
    anfitrion.tick = 200;
    invitado.ingestSnapshot(anfitrion.toDeltaSnapshot());
    expect(invitado.necesitaEstadoCompleto, isTrue);

    final corto = _estadoAnfitrion(2)..tick = 150;
    invitado.ingestSnapshot(corto.toSnapshot());

    expect(invitado.necesitaEstadoCompleto, isTrue);
    expect(invitado.state.carves.length, 2);
    expect(invitado.state.tick, 200);
  });

  test('El borrador del servidor no pisa la partida', () {
    final invitado = _sesionInvitado();
    final actual = _estadoAnfitrion(3)..tick = 40;
    invitado.ingestSnapshot(actual.toSnapshot());

    invitado.ingestSnapshot({
      'fase': 'en_juego',
      'semilla': 9,
      'jugadores': <Object>[],
    });

    expect(invitado.state.tick, 40);
    expect(invitado.state.carves.length, 3);
    expect(invitado.state.phase, TurnPhase.idleTurn);
  });

  test('El fin se queda aunque llegue un vuelo con el reloj por delante', () {
    final invitado = _sesionInvitado();
    final vuelo = _estadoAnfitrion(1)
      ..tick = 500
      ..phase = TurnPhase.projectileFlight;
    invitado.ingestSnapshot(vuelo.toSnapshot());
    expect(invitado.state.phase, TurnPhase.projectileFlight);

    final fin = _estadoAnfitrion(1)
      ..tick = 490
      ..phase = TurnPhase.gameOver;
    invitado.ingestSnapshot(fin.toSnapshot());
    expect(invitado.state.phase, TurnPhase.gameOver);

    final rezagado = _estadoAnfitrion(1)
      ..tick = 500
      ..phase = TurnPhase.projectileFlight;
    invitado.ingestSnapshot(rezagado.toSnapshot());

    expect(invitado.state.phase, TurnPhase.gameOver);
  });

  test('Un estado atrasado de la misma partida no cambia el mapa', () {
    final invitado = _sesionInvitado();
    final actual = _estadoAnfitrion(3)
      ..tick = 4000
      ..mapId = 'bahia_bigote';
    invitado.ingestSnapshot(actual.toSnapshot());
    invitado.instalarTerreno(
      TerrainMask.flatGround(width: 1800, height: 900, groundTopY: 600),
    );
    expect(invitado.state.terrain.width, 1800);

    final atrasado = _estadoAnfitrion(1)
      ..tick = 3500
      ..mapId = 'bahia_bigote';
    invitado.ingestSnapshot(atrasado.toSnapshot());

    expect(invitado.state.tick, 4000);
    expect(invitado.state.terrain.width, 1800);
    expect(invitado.state.carves.length, 3);
    expect(invitado.sueloPendiente, isFalse);
  });

  test('Un HTTP del arranque no remonta el mapa a mitad de partida', () {
    final invitado = _sesionInvitado();
    final actual = _estadoAnfitrion(3)
      ..tick = 400
      ..mapId = 'bahia_bigote';
    invitado.ingestSnapshot(actual.toSnapshot());
    invitado.instalarTerreno(
      TerrainMask.flatGround(width: 1800, height: 900, groundTopY: 600),
    );

    final atrasado = _estadoAnfitrion(0)
      ..tick = 12
      ..mapId = 'bahia_bigote';
    invitado.ingestSnapshot(atrasado.toSnapshot());

    expect(invitado.state.tick, 400);
    expect(invitado.state.carves.length, 3);
    expect(invitado.state.terrain.width, 1800);
    expect(invitado.sueloPendiente, isFalse);
  });
}
