import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/config/game_config.dart';
import 'package:crazy_game/game/core/events/game_event.dart';
import 'package:crazy_game/game/core/models/fire_power.dart';
import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/models/turn_phase.dart';
import 'package:crazy_game/game/core/session/snapshot_game_session.dart';

/// El invitado de una sala online ocupa el slot 4 (primer hueco del equipo
/// rosa), no el 1.
const _rival = PlayerId.player5;

SnapshotGameSession _sesionInvitado() => SnapshotGameSession(
      seats: const [
        MatchSeat(id: PlayerId.player1, team: 0),
        MatchSeat(id: _rival, team: 1),
      ],
      localPlayerId: _rival,
    );

Map<String, dynamic> _snapshotTurnoDelRival(double x) => {
      'tick': 10,
      'phase': 'idleTurn',
      'active': _rival.slot,
      'players': [
        {'id': 0, 'x': GameConfig.player1StartX, 'y': 100.0},
        {'id': _rival.slot, 'x': x, 'y': 100.0},
      ],
    };

void main() {
  test('Mientras camino el snapshot atrasado no me devuelve hacia atras', () {
    final sesion = _sesionInvitado();
    final inicial = GameConfig.player2StartX.toDouble();
    sesion.ingestSnapshot(_snapshotTurnoDelRival(inicial));

    sesion.apply(const Move(playerId: _rival, direction: -1));
    for (var i = 0; i < 20; i++) {
      sesion.apply(const Tick());
    }
    final predicho = sesion.state.playerById(_rival).x;
    expect(predicho, lessThan(inicial));

    // Llega el estado del anfitrion, que todavia no sabe que me he movido.
    sesion.ingestSnapshot(_snapshotTurnoDelRival(inicial));

    expect(sesion.state.playerById(_rival).x, predicho);
  });

  test('Al soltar, un estado que aun no camino no me devuelve al borde', () {
    final sesion = _sesionInvitado();
    final inicial = GameConfig.player2StartX.toDouble();
    sesion.ingestSnapshot(_snapshotTurnoDelRival(inicial));

    sesion.apply(const Move(playerId: _rival, direction: -1));
    for (var i = 0; i < 20; i++) {
      sesion.apply(const Tick());
    }
    final predicho = sesion.state.playerById(_rival).x;
    sesion.apply(const Move(playerId: _rival, direction: 0));

    sesion.ingestSnapshot({
      'tick': 12,
      'phase': 'idleTurn',
      'active': _rival.slot,
      'players': [
        {'id': _rival.slot, 'x': inicial, 'y': 100.0, 'walked': 0},
      ],
    });

    expect(sesion.state.playerById(_rival).x, predicho);

    // Medio segundo despues, si el anfitrion sigue sin caminar, su estado manda.
    sesion.ingestSnapshot({
      'tick': 40,
      'phase': 'idleTurn',
      'active': _rival.slot,
      'players': [
        {'id': _rival.slot, 'x': inicial, 'y': 100.0, 'walked': 0},
      ],
    });

    expect(sesion.state.playerById(_rival).x, inicial);
  });

  test('Una foto de la ronda anterior no pisa la ronda nueva', () {
    final sesion = _sesionInvitado();
    sesion.ingestSnapshot({
      'tick': 4000,
      'phase': 'gameOver',
      'active': 0,
      'carveBase': 0,
      'carveTotal': 2,
      'carves': [
        {'x': 10, 'y': 10, 'r': 8},
        {'x': 20, 'y': 20, 'r': 8},
      ],
      'players': [
        {'id': 0, 'x': 100.0, 'y': 100.0},
        {'id': _rival.slot, 'x': 200.0, 'y': 100.0},
      ],
    });
    sesion.ingestSnapshot({
      'tick': 8,
      'phase': 'idleTurn',
      'active': _rival.slot,
      'carveBase': 0,
      'carveTotal': 0,
      'carves': [],
      'players': [
        {'id': _rival.slot, 'x': 640.0, 'y': 120.0},
      ],
    });

    expect(sesion.state.tick, 8);
    expect(sesion.state.playerById(_rival).x, 640);

    sesion.ingestSnapshot({
      'tick': 4200,
      'phase': 'gameOver',
      'active': 0,
      'carveBase': 0,
      'carveTotal': 2,
      'carves': [
        {'x': 10, 'y': 10, 'r': 8},
        {'x': 20, 'y': 20, 'r': 8},
      ],
      'players': [
        {'id': _rival.slot, 'x': 10.0, 'y': 10.0},
      ],
    });

    expect(sesion.state.tick, 8);
    expect(sesion.state.playerById(_rival).x, 640);
  });

  test('La posicion de los demas siempre la manda el anfitrion', () {
    final sesion = _sesionInvitado();
    sesion.ingestSnapshot(_snapshotTurnoDelRival(GameConfig.player2StartX.toDouble()));

    sesion.apply(const Move(playerId: _rival, direction: -1));
    sesion.apply(const Tick());

    final movido = {
      'tick': 12,
      'phase': 'idleTurn',
      'active': _rival.slot,
      'players': [
        {'id': 0, 'x': 321.0, 'y': 100.0},
      ],
    };
    sesion.ingestSnapshot(movido);

    expect(sesion.state.playerById(PlayerId.player1).x, 321.0);
  });

  test('Al disparar la bala sale al instante, sin esperar al anfitrion', () {
    final sesion = _sesionInvitado();
    sesion.ingestSnapshot(_snapshotTurnoDelRival(GameConfig.player2StartX.toDouble()));

    sesion.apply(const Fire(playerId: _rival));

    expect(sesion.state.projectile, isNotNull);
    expect(sesion.state.phase, TurnPhase.projectileFlight);

    final x0 = sesion.state.projectile!.x;
    for (var i = 0; i < 12; i++) {
      sesion.apply(const Tick());
    }
    expect(sesion.state.projectile!.x, isNot(x0));
  });

  test('El disparo adelantado usa la gravedad y el dano del mobile', () {
    final sesion = _sesionInvitado();
    sesion.ingestSnapshot({
      'tick': 10,
      'phase': 'idleTurn',
      'active': _rival.slot,
      'players': [
        {
          'id': _rival.slot,
          'x': 400.0,
          'y': 100.0,
          'mobile': 'cajapulta',
          'shot': 1,
        },
      ],
    });

    sesion.apply(const Fire(playerId: _rival));

    final bala = sesion.state.projectile!;
    expect(bala.gravityScale, 1.45);
    expect(bala.damage, 160);
    expect(bala.radius, 40);
  });

  test('Un snapshot viejo no borra el disparo que ya estoy pintando', () {
    final sesion = _sesionInvitado();
    sesion.ingestSnapshot(_snapshotTurnoDelRival(GameConfig.player2StartX.toDouble()));
    sesion.apply(const Fire(playerId: _rival));
    expect(sesion.state.projectile, isNotNull);

    sesion.ingestSnapshot(_snapshotTurnoDelRival(GameConfig.player2StartX.toDouble()));

    expect(sesion.state.projectile, isNotNull);
    expect(sesion.state.phase, TurnPhase.projectileFlight);
  });

  test('Si el anfitrion no recibio el disparo, el snapshot nuevo manda', () {
    final sesion = _sesionInvitado();
    sesion.ingestSnapshot(_snapshotTurnoDelRival(GameConfig.player2StartX.toDouble()));
    sesion.apply(const Fire(playerId: _rival));

    sesion.ingestSnapshot({
      ..._snapshotTurnoDelRival(GameConfig.player2StartX.toDouble()),
      'tick': 80,
    });

    expect(sesion.state.projectile, isNull);
    expect(sesion.state.phase, TurnPhase.idleTurn);
  });

  test('Al soltar el ángulo, un snapshot atrasado no devuelve el cañón', () {
    final sesion = _sesionInvitado();
    sesion.ingestSnapshot({
      ..._snapshotTurnoDelRival(GameConfig.player2StartX.toDouble()),
      'players': [
        {
          'id': _rival.slot,
          'x': GameConfig.player2StartX.toDouble(),
          'y': 100.0,
          'angle': GameConfig.degToRad(135),
        },
      ],
    });

    sesion.apply(const AdjustAngle(playerId: _rival, deltaDeg: 1));
    for (var i = 0; i < 12; i++) {
      sesion.apply(const Tick());
    }
    sesion.apply(const AdjustAngle(playerId: _rival, deltaDeg: 0));
    final local = sesion.state.playerById(_rival).angleRad;
    expect(local, isNot(GameConfig.degToRad(135)));

    sesion.ingestSnapshot({
      'tick': 12,
      'phase': 'idleTurn',
      'active': _rival.slot,
      'players': [
        {
          'id': _rival.slot,
          'x': GameConfig.player2StartX.toDouble(),
          'y': 100.0,
          'angle': GameConfig.degToRad(135),
        },
      ],
    });
    expect(sesion.state.playerById(_rival).angleRad, closeTo(local, 0.0001));

    sesion.ingestSnapshot({
      'tick': 40,
      'phase': 'idleTurn',
      'active': _rival.slot,
      'players': [
        {
          'id': _rival.slot,
          'x': GameConfig.player2StartX.toDouble(),
          'y': 100.0,
          'angle': GameConfig.degToRad(135),
        },
      ],
    });
    expect(
      sesion.state.playerById(_rival).angleRad,
      closeTo(GameConfig.degToRad(135), 0.0001),
    );
  });

  test('Al confirmar el disparo, la bala atrasada del host no me hace retroceder', () {
    final sesion = _sesionInvitado();
    sesion.ingestSnapshot(_snapshotTurnoDelRival(GameConfig.player2StartX.toDouble()));
    sesion.apply(const Fire(playerId: _rival));
    for (var i = 0; i < 18; i++) {
      sesion.apply(const Tick());
    }
    final local = sesion.state.projectile!;
    final xLocal = local.x;
    expect(xLocal, lessThan(GameConfig.player2StartX.toDouble()));

    sesion.ingestSnapshot({
      'tick': 40,
      'phase': 'projectileFlight',
      'active': _rival.slot,
      'proj': {
        'x': xLocal + 36,
        'y': local.y,
        'vx': local.vx,
        'vy': local.vy,
        'owner': _rival.slot,
      },
      'players': [
        {'id': 0, 'x': GameConfig.player1StartX, 'y': 100.0},
        {'id': _rival.slot, 'x': GameConfig.player2StartX, 'y': 100.0},
      ],
    });

    expect(sesion.state.projectile?.x, closeTo(xLocal, 0.01));
    expect(sesion.previendoDisparoPropio, isTrue);

    sesion.apply(const Tick());
    expect(sesion.state.projectile!.x, lessThan(xLocal));
  });

  test('Cuando el anfitrion confirma el disparo manda el de el', () {
    final sesion = _sesionInvitado();
    sesion.ingestSnapshot(_snapshotTurnoDelRival(GameConfig.player2StartX.toDouble()));
    sesion.apply(const Fire(playerId: _rival));

    sesion.ingestSnapshot({
      'tick': 40,
      'phase': 'projectileFlight',
      'active': _rival.slot,
      'proj': {'x': 800.0, 'y': 90.0, 'vx': -10.0, 'vy': 5.0, 'owner': _rival.slot},
      'players': [
        {'id': 0, 'x': GameConfig.player1StartX, 'y': 100.0},
        {'id': _rival.slot, 'x': GameConfig.player2StartX, 'y': 100.0},
      ],
    });

    expect(sesion.state.projectile?.x, 800.0);
    expect(sesion.state.phase, TurnPhase.projectileFlight);
  });

  test('El historial de chat viaja en el snapshot', () {
    final sesion = _sesionInvitado();
    sesion.ingestSnapshot({
      ..._snapshotTurnoDelRival(GameConfig.player2StartX.toDouble()),
      'chat': [
        {'id': 0, 'name': 'Ana', 'text': 'Suerte', 'until': 400},
      ],
      'turnStart': 10,
      'order': [0, _rival.slot],
    });

    expect(sesion.state.visibleChat.single.text, 'Suerte');
    expect(sesion.state.turnOrder, [PlayerId.player1, _rival]);
  });

  test('SayAudio remoto pinta el globo y no reenvia el audio', () {
    final enviados = <GameEvent>[];
    final sesion = SnapshotGameSession(
      seats: const [
        MatchSeat(id: PlayerId.player1, team: 0),
        MatchSeat(id: _rival, team: 1),
      ],
      localPlayerId: _rival,
      onLocalInput: enviados.add,
    );
    sesion.ingestSnapshot(_snapshotTurnoDelRival(GameConfig.player2StartX.toDouble()));
    sesion.applyRemote(
      const SayAudio(
        playerId: PlayerId.player1,
        url: 'https://ejemplo.test/nota.wav',
        durationSeconds: 5,
      ),
    );

    expect(sesion.state.playerById(PlayerId.player1).speechText,
        GameConfig.speechAudioMark);
    expect(sesion.state.visibleChat.single.text, GameConfig.speechAudioMark);
    expect(enviados, isEmpty);
  });

  test('CycleFirePower del invitado cambia solo su potencia', () {
    final enviados = <GameEvent>[];
    final sesion = SnapshotGameSession(
      seats: const [
        MatchSeat(id: PlayerId.player1, team: 0),
        MatchSeat(id: _rival, team: 1),
      ],
      localPlayerId: _rival,
      onLocalInput: enviados.add,
    );
    sesion.ingestSnapshot({
      ..._snapshotTurnoDelRival(GameConfig.player2StartX.toDouble()),
      'players': [
        {
          'id': 0,
          'x': GameConfig.player1StartX,
          'y': 100.0,
          'power': 'medium',
        },
        {
          'id': _rival.slot,
          'x': GameConfig.player2StartX,
          'y': 100.0,
          'power': 'medium',
        },
      ],
    });

    sesion.apply(const CycleFirePower(playerId: _rival));

    expect(sesion.state.playerById(_rival).firePower, FirePower.strong);
    expect(sesion.state.playerById(PlayerId.player1).firePower, FirePower.medium);
    expect(enviados.whereType<CycleFirePower>(), hasLength(1));

    sesion.ingestSnapshot({
      'tick': 11,
      'phase': 'idleTurn',
      'active': _rival.slot,
      'players': [
        {
          'id': 0,
          'x': GameConfig.player1StartX,
          'y': 100.0,
          'power': 'strong',
        },
        {
          'id': _rival.slot,
          'x': GameConfig.player2StartX,
          'y': 100.0,
          'power': 'medium',
        },
      ],
    });

    expect(sesion.state.playerById(_rival).firePower, FirePower.strong);
    expect(sesion.state.playerById(PlayerId.player1).firePower, FirePower.strong);
  });

  test('El fin de partida se pinta aunque falten crateres', () {
    final sesion = _sesionInvitado();
    sesion.ingestSnapshot({
      'tick': 100,
      'phase': 'idleTurn',
      'active': 0,
      'carveBase': 0,
      'carveTotal': 2,
      'carves': [
        {'x': 10.0, 'y': 10.0, 'r': 8.0},
        {'x': 20.0, 'y': 20.0, 'r': 8.0},
      ],
      'players': [
        {'id': 0, 'x': 100.0, 'y': 100.0},
        {'id': _rival.slot, 'x': 200.0, 'y': 100.0},
      ],
    });
    sesion.ingestSnapshot({
      'tick': 110,
      'phase': 'explosion',
      'active': 0,
      'carveBase': 8,
      'carveTotal': 12,
      'carves': [
        {'x': 30.0, 'y': 30.0, 'r': 8.0},
        {'x': 40.0, 'y': 40.0, 'r': 8.0},
        {'x': 50.0, 'y': 50.0, 'r': 8.0},
        {'x': 60.0, 'y': 60.0, 'r': 8.0},
      ],
      'players': [
        {'id': 0, 'x': 100.0, 'y': 100.0, 'hp': 0},
        {'id': _rival.slot, 'x': 200.0, 'y': 100.0},
      ],
    });
    expect(sesion.necesitaEstadoCompleto, isTrue);

    sesion.ingestSnapshot({
      'tick': 90,
      'phase': 'gameOver',
      'active': 0,
      'winningTeam': 1,
      'carveBase': 0,
      'carveTotal': 3,
      'carves': [
        {'x': 10.0, 'y': 10.0, 'r': 8.0},
        {'x': 20.0, 'y': 20.0, 'r': 8.0},
        {'x': 70.0, 'y': 70.0, 'r': 8.0},
      ],
      'players': [
        {'id': 0, 'x': 100.0, 'y': 100.0, 'hp': 0},
        {'id': _rival.slot, 'x': 200.0, 'y': 100.0},
      ],
    });

    expect(sesion.state.phase, TurnPhase.gameOver);
    expect(sesion.state.winningTeam, 1);
  });
}
