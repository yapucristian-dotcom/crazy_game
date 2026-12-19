import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/config/game_config.dart';
import 'package:crazy_game/game/core/events/game_event.dart';
import 'package:crazy_game/game/core/models/fire_power.dart';
import 'package:crazy_game/game/core/models/mobile_catalogo.dart';
import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/models/turn_phase.dart';
import 'package:crazy_game/game/core/session/local_game_session.dart';

void main() {
  test('StartMatch deja una partida lista para el turno del jugador 1', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);

    expect(session.state.phase, TurnPhase.idleTurn);
    expect(session.state.activePlayerId, PlayerId.player1);
    expect(session.state.player1.hp, GameConfig.maxHp);
    expect(session.state.player2.hp, GameConfig.maxHp);
    expect(session.state.winner, isNull);
    expect(session.state.projectile, isNull);

    expect(session.state.player1.x, lessThan(session.state.player2.x));
    expect(session.state.player1.facing, 1);
    expect(session.state.player2.facing, -1);
    expect(
      (session.state.player2.x - session.state.player1.x).abs(),
      greaterThanOrEqualTo(GameConfig.spawnMinSeparation),
    );

    expect(session.state.terrain.isSolid(GameConfig.worldWidth ~/ 2, 10), isFalse);
    expect(
      session.state.player1.y,
      closeTo(
        session.state.terrain.surfaceYNear(
              session.state.player1.x.round(),
              session.state.player1.y,
              maxClimb: GameConfig.maxClimbPx,
            ) -
            GameConfig.playerRadius,
        0.6,
      ),
    );
  });

  test('StartMatch reinicia el estado aunque se hubiera mutado', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.state.player1.hp = 0;
    session.state.phase = TurnPhase.gameOver;

    session.apply(const StartMatch());

    expect(session.state.player1.hp, GameConfig.maxHp);
    expect(session.state.phase, TurnPhase.idleTurn);
    expect(session.state.activePlayerId, PlayerId.player1);
  });

  test('Move + Tick desplaza al jugador activo sobre el terreno', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final startX = session.state.player1.x;
    final idleX = session.state.player2.x;

    session.apply(const Move(playerId: PlayerId.player1, direction: 1));
    for (var i = 0; i < 20; i++) {
      session.apply(const Tick());
    }

    expect(session.state.player1.x, greaterThan(startX + 20));
    expect(session.state.player1.facing, 1);
    expect(session.state.player2.x, idleX);
    expect(
      session.state.player1.y,
      closeTo(
        session.state.terrain.surfaceYNear(
              session.state.player1.x.round(),
              session.state.player1.y,
              maxClimb: GameConfig.maxClimbPx,
            ) -
            GameConfig.playerRadius,
        0.6,
      ),
    );
    expect(session.state.player1.walking, isTrue);
    expect(session.state.player2.walking, isFalse);

    session.apply(const Move(playerId: PlayerId.player1, direction: 0));
    session.apply(const Tick());
    expect(session.state.player1.walking, isFalse);
  });

  test('El jugador inactivo no puede moverse', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final x2 = session.state.player2.x;

    session.apply(const Move(playerId: PlayerId.player2, direction: -1));
    for (var i = 0; i < 30; i++) {
      session.apply(const Tick());
    }

    expect(session.state.player2.x, x2);
  });

  test('El caminar del turno se corta a 3 anchos de gato', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.state.player1
      ..x = 200
      ..y = session.state.terrain.surfaceYNear(200, 154, maxClimb: 6) -
          GameConfig.playerRadius
      ..walkedThisTurn = 0;
    final startX = session.state.player1.x;

    session.apply(const Move(playerId: PlayerId.player1, direction: 1));
    for (var i = 0; i < GameConfig.ticksPerSecond; i++) {
      session.apply(const Tick());
    }

    expect(
      session.state.player1.walkedThisTurn,
      closeTo(GameConfig.walkBudgetPerTurn, 2),
    );
    expect(
      session.state.player1.x,
      closeTo(startX + GameConfig.walkBudgetPerTurn, 3),
    );
    expect(session.state.player1.walking, isFalse);
  });

  test('Sin cupo de pasos aún se puede voltear la mira', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.state.player1
      ..x = 200
      ..walkedThisTurn = GameConfig.walkBudgetPerTurn
      ..facing = 1
      ..angleRad = GameConfig.degToRad(45);
    final x = session.state.player1.x;

    session.apply(const Move(playerId: PlayerId.player1, direction: -1));
    session.apply(const Tick());

    expect(session.state.player1.x, x);
    expect(session.state.player1.facing, -1);
    expect(
      CatalogoMobiles.anguloRelativo(session.state.player1),
      closeTo(45, 0.5),
    );
  });

  test('AdjustAngle hacia el cielo acerca el cañón a 90°', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final start = session.state.player1.angleRad;

    session.apply(
      const AdjustAngle(playerId: PlayerId.player1, deltaDeg: 1),
    );

    expect(session.state.player1.angleRad, greaterThan(start));
  });

  test('Fire lanza un proyectil en parábola y bloquea el input', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final startX = session.state.player1.x;

    session.apply(const Fire(playerId: PlayerId.player1));

    expect(session.state.phase, TurnPhase.projectileFlight);
    expect(session.state.projectile, isNotNull);
    expect(session.state.isInputAllowed, isFalse);

    final spawnX = session.state.projectile!.x;
    final spawnY = session.state.projectile!.y;

    for (var i = 0; i < 8; i++) {
      session.apply(const Tick());
    }

    expect(session.state.projectile, isNotNull);
    expect(session.state.projectile!.x, greaterThan(spawnX));
    expect(session.state.projectile!.y, lessThan(spawnY));
    expect(session.state.player1.x, startX);
  });

  test('CycleFirePower recorre leve, medio y fuerte', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    expect(session.state.player1.firePower, FirePower.medium);

    session.apply(const CycleFirePower(playerId: PlayerId.player1));
    expect(session.state.player1.firePower, FirePower.strong);

    session.apply(const CycleFirePower(playerId: PlayerId.player1));
    expect(session.state.player1.firePower, FirePower.light);

    session.apply(const CycleFirePower(playerId: PlayerId.player1));
    expect(session.state.player1.firePower, FirePower.medium);
    expect(session.state.player2.firePower, FirePower.medium);
  });

  test('El jugador inactivo no cambia la potencia', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.apply(const CycleFirePower(playerId: PlayerId.player2));
    expect(session.state.player2.firePower, FirePower.medium);
    expect(session.state.player1.firePower, FirePower.medium);
  });

  test('Fire leve sale más lento que medio y fuerte más rápido', () {
    double vxAfter(FirePower power) {
      final session = LocalGameSession(openingPlayer: PlayerId.player1);
      session.state.player1.firePower = power;
      session.apply(const Fire(playerId: PlayerId.player1));
      return session.state.projectile!.vx;
    }

    final light = vxAfter(FirePower.light);
    final medium = vxAfter(FirePower.medium);
    final strong = vxAfter(FirePower.strong);
    expect(light, lessThan(medium));
    expect(medium, lessThan(strong));
  });

  test('Fire con fracción usa la barra continua', () {
    double vxAfter(double? fraction) {
      final session = LocalGameSession(openingPlayer: PlayerId.player1);
      session.apply(Fire(playerId: PlayerId.player1, powerFraction: fraction));
      return session.state.projectile!.vx.abs();
    }

    expect(vxAfter(0), lessThan(vxAfter(0.5)));
    expect(vxAfter(0.5), lessThan(vxAfter(1)));
  });

  test('Un Fire sin fracción ignora la barra que quedaba de antes', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.apply(const SetFirePower(playerId: PlayerId.player1, fraction: 1));
    expect(session.state.player1.firePowerFraction, 1);

    session.apply(const Fire(playerId: PlayerId.player1));
    expect(session.state.player1.firePowerFraction, isNull);
    expect(
      session.state.projectile!.vx.abs(),
      closeTo(FirePower.medium.speed * 0.7071, 40),
    );
  });

  test('El jugador inactivo no puede disparar', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.apply(const Fire(playerId: PlayerId.player2));
    expect(session.state.projectile, isNull);
    expect(session.state.phase, TurnPhase.idleTurn);
  });

  test('Un disparo que se abre y sale del mapa no deja el turno congelado', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final player = session.state.player1;
    player.mobile = 'michilaser';
    player.selectedShot = 2;
    player.angleRad = math.pi / 2;
    player.firePower = FirePower.strong;
    // Ya casi fuera del cielo: los dos fragmentos cruzan el borde juntos.
    player.y = -40;

    session.apply(const Fire(playerId: PlayerId.player1));

    for (var i = 0; i < 120 && session.state.phase == TurnPhase.projectileFlight; i++) {
      session.apply(const Tick());
    }

    expect(session.state.phase, TurnPhase.idleTurn);
    expect(session.state.projectile, isNull);
    expect(session.state.carves, isEmpty);
    expect(session.state.activePlayerId, PlayerId.player2);
  });

  test('Al impactar el terreno hay explosión y cráter', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    _plantOnPeak(session, PlayerId.player1);
    session.apply(const Fire(playerId: PlayerId.player1));

    for (var i = 0; i < 400; i++) {
      session.apply(const Tick());
      if (session.state.explosion != null) {
        break;
      }
    }

    final explosion = session.state.explosion;
    expect(explosion, isNotNull);
    expect(session.state.phase, TurnPhase.explosion);
    expect(session.state.projectile, isNull);
    expect(
      session.state.terrain.isSolid(explosion!.x.round(), explosion.y.round()),
      isFalse,
    );

    for (var i = 0; i < 80; i++) {
      session.apply(const Tick());
    }

    expect(session.state.explosion, isNull);
    expect(session.state.phase, TurnPhase.idleTurn);
    expect(session.state.activePlayerId, PlayerId.player2);
  });

  test('Tras dos disparos resueltos vuelve el turno al jugador 1', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    _resolveShot(session);
    expect(session.state.activePlayerId, PlayerId.player2);
    _resolveShot(session);
    expect(session.state.activePlayerId, PlayerId.player1);
    expect(session.state.phase, TurnPhase.idleTurn);
  });

  test('Si un jugador llega a 0 HP la partida termina', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.state.player2.hp = 0;
    _resolveShot(session);
    expect(session.state.phase, TurnPhase.gameOver);
    expect(session.state.winner, PlayerId.player1);
    expect(session.state.isInputAllowed, isFalse);
  });

  test('StartMatch reinicia una partida terminada', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.state.player2.hp = 0;
    _resolveShot(session);
    expect(session.state.phase, TurnPhase.gameOver);

    session.apply(const StartMatch());

    expect(session.state.phase, TurnPhase.idleTurn);
    expect(session.state.winner, isNull);
    expect(session.state.player1.hp, GameConfig.maxHp);
    expect(session.state.player2.hp, GameConfig.maxHp);
    expect(session.state.activePlayerId, PlayerId.player1);
    expect(session.state.explosion, isNull);
    expect(session.state.projectile, isNull);
  });

  test('Say pone una frase en el jugador del turno', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);

    session.apply(const Say(playerId: PlayerId.player1, text: '  ¡Cuidado!  '));

    expect(session.state.player1.speechText, '¡Cuidado!');
    expect(session.state.player1.isSpeakingAt(session.state.tick), isTrue);
    expect(session.state.player2.isSpeakingAt(session.state.tick), isFalse);
  });

  test('Say del rival se acepta aunque no sea su turno; vacio no hace nada', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);

    session.apply(const Say(playerId: PlayerId.player2, text: 'Hola'));
    session.apply(const Say(playerId: PlayerId.player1, text: '   '));

    expect(session.state.player2.speechText, 'Hola');
    expect(session.state.player1.speechText, isNull);
  });

  test('Say recorta el texto y Fire oculta la nube', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final long = 'x' * 80;
    session.apply(Say(playerId: PlayerId.player1, text: long));

    expect(session.state.player1.speechText, 'x' * GameConfig.maxSpeechChars);

    session.apply(const Fire(playerId: PlayerId.player1));
    expect(session.state.player1.isSpeakingAt(session.state.tick), isFalse);
  });

  test('La frase se oculta al cumplirse el tiempo', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.apply(const Say(playerId: PlayerId.player1, text: 'Hola'));

    for (var i = 0; i < GameConfig.speechDurationTicks; i++) {
      session.apply(const Tick());
    }

    expect(session.state.player1.isSpeakingAt(session.state.tick), isFalse);
  });

  test('En sala online el turno pasa al slot del rival y este puede jugar', () {
    // En una sala de red el anfitrion es el slot 0 y el invitado del equipo
    // rosa es el slot 4, no el 1.
    final session = LocalGameSession(
      openingPlayer: PlayerId.player1,
      seats: const [
        MatchSeat(id: PlayerId.player1, team: 0),
        MatchSeat(id: PlayerId.player5, team: 1),
      ],
    );

    expect(session.state.activePlayerId, PlayerId.player1);

    _resolveShot(session);

    expect(session.state.activePlayerId, PlayerId.player5);
    expect(session.state.phase, TurnPhase.idleTurn);
    expect(session.state.activePlayer.id, PlayerId.player5);

    final antes = session.state.playerById(PlayerId.player5).x;
    session.apply(const Move(playerId: PlayerId.player5, direction: -1));
    for (var i = 0; i < 30; i++) {
      session.apply(const Tick());
    }

    expect(session.state.playerById(PlayerId.player5).x, lessThan(antes));
  });

  test('activePlayer no revienta si el turno apunta a un ausente', () {
    final session = LocalGameSession(
      seats: const [
        MatchSeat(id: PlayerId.player1, team: 0),
        MatchSeat(id: PlayerId.player5, team: 1),
      ],
    );
    session.state.activePlayerId = PlayerId.player8;

    expect(session.state.activePlayer.id, PlayerId.player1);
  });

  test('applyJson lee speechUntil aunque venga como texto', () {
    final player = LocalGameSession(openingPlayer: PlayerId.player1).state.player1;
    player.applyJson({'speech': 'Hola', 'speechUntil': '180'});

    expect(player.speechText, 'Hola');
    expect(player.speechUntilTick, 180);
    expect(player.isSpeakingAt(100), isTrue);
  });

  test('applyJson puede conservar la potencia local', () {
    final player =
        LocalGameSession(openingPlayer: PlayerId.player1).state.player1;
    player.firePower = FirePower.strong;
    player.applyJson(
      {'power': 'light', 'x': 10.0, 'y': 20.0},
      conservarPotencia: true,
    );

    expect(player.firePower, FirePower.strong);
    expect(player.x, 10);
  });

  test('applyRemote simula sin volver a mandar la accion a la red', () {
    final enviadas = <GameEvent>[];
    final session = LocalGameSession(onLocalInput: enviadas.add, openingPlayer: PlayerId.player1);

    session.applyRemote(const Move(playerId: PlayerId.player1, direction: 1));

    expect(enviadas, isEmpty);
    expect(session.state.player1.walking, isFalse);
    session.apply(const Tick());
    expect(session.state.player1.walking, isTrue);
  });

  test('si no dispara en 50 segundos pasa el turno', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    expect(session.state.turnSecondsLeft, GameConfig.turnDurationSeconds);

    for (var i = 0; i < GameConfig.turnDurationTicks; i++) {
      session.apply(const Tick());
    }

    expect(session.state.activePlayerId, PlayerId.player2);
    expect(session.state.phase, TurnPhase.idleTurn);
    expect(session.state.turnSecondsLeft, GameConfig.turnDurationSeconds);
  });

  test('el primer turno se sortea entre los jugadores', () {
    final vistos = <PlayerId>{};
    for (var i = 0; i < 50; i++) {
      vistos.add(LocalGameSession(random: math.Random(i)).state.activePlayerId);
    }
    expect(vistos, containsAll([PlayerId.player1, PlayerId.player2]));
  });

  test('Say deja rastro en el historial de la esquina', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.apply(const Say(playerId: PlayerId.player1, text: 'Cuidado'));

    expect(session.state.visibleChat, isNotEmpty);
    expect(session.state.visibleChat.single.text, 'Cuidado');
    expect(session.state.toSnapshot()['chat'], isNotEmpty);
  });

  test('SayAudio pone la marca y no mete la URL en el estado', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    const url = 'https://ejemplo.test/crazycat/1/nota.wav';
    session.apply(
      const SayAudio(
        playerId: PlayerId.player1,
        url: url,
        durationSeconds: 7,
      ),
    );

    expect(session.state.player1.speechText, GameConfig.speechAudioMark);
    expect(session.state.visibleChat.single.text, GameConfig.speechAudioMark);
    expect(session.state.toSnapshot().toString(), isNot(contains(url)));

    final red = gameEventToNetwork(
      const SayAudio(
        playerId: PlayerId.player2,
        url: url,
        durationSeconds: 4,
      ),
    );
    expect(red['tipo'], 'say_audio');
    expect(red['payload']['url'], url);
    expect(red['payload']['duracion'], 4);
    final deVuelta = gameEventFromNetwork(red);
    expect(deVuelta, isA<SayAudio>());
    expect((deVuelta as SayAudio).url, url);
  });
}

void _plantOnPeak(LocalGameSession session, PlayerId id) {
  final player = session.state.playerById(id);
  final x = id == PlayerId.player1 ? 220.0 : 1060.0;
  player
    ..x = x
    ..y = session.state.terrain.surfaceYNear(x.round(), 154, maxClimb: 6) -
        GameConfig.playerRadius
    ..facing = id == PlayerId.player1 ? 1 : -1
    ..angleRad = GameConfig.degToRad(id == PlayerId.player1 ? 45 : 135);
}

void _resolveShot(LocalGameSession session) {
  _plantOnPeak(session, session.state.activePlayerId);
  session.apply(Fire(playerId: session.state.activePlayerId));
  for (var i = 0; i < 500; i++) {
    session.apply(const Tick());
    if (session.state.phase == TurnPhase.idleTurn ||
        session.state.phase == TurnPhase.gameOver) {
      return;
    }
  }
}
