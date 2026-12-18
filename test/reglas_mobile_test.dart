import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/config/game_config.dart';
import 'package:crazy_game/game/core/events/game_event.dart';
import 'package:crazy_game/game/core/models/mobile_catalogo.dart';
import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/models/projectile_state.dart';
import 'package:crazy_game/game/core/models/semilla_viento.dart';
import 'package:crazy_game/game/core/models/terrain_mask.dart';
import 'package:crazy_game/game/core/models/turn_phase.dart';
import 'package:crazy_game/game/core/session/local_game_session.dart';
import 'package:crazy_game/game/core/systems/physics_system.dart';

void main() {
  test('fromAlpha marca sólido solo donde el alfa es mayor que cero', () {
    final alpha = Uint8List.fromList([0, 200, 0, 12]);
    final mask = TerrainMask.fromAlpha(width: 2, height: 2, alpha: alpha);

    expect(mask.isSolid(0, 0), isFalse);
    expect(mask.isSolid(1, 0), isTrue);
    expect(mask.isSolid(0, 1), isFalse);
    expect(mask.isSolid(1, 1), isTrue);
  });

  test('la misma semilla repite el viento y otra lo cambia', () {
    final a = [
      for (var turno = 1; turno <= 5; turno++) SemillaViento.aceleracion(99, turno),
    ];
    final b = [
      for (var turno = 1; turno <= 5; turno++) SemillaViento.aceleracion(99, turno),
    ];
    expect(a, b);
    expect(a.first, inInclusiveRange(-20, 20));
    expect(SemillaViento.aceleracion(99, 1), isNot(SemillaViento.aceleracion(100, 1)));
  });

  test('el viento empuja el proyectil y el punto rojo no lo siente', () {
    final fisica = PhysicsSystem();
    final conViento = _bala(factor: 1);
    final sordo = _bala(factor: 0);
    for (var i = 0; i < 30; i++) {
      fisica.integrateProjectile(conViento, GameConfig.tickDt, wind: 20);
      fisica.integrateProjectile(sordo, GameConfig.tickDt, wind: 20);
    }
    expect(conViento.vx, greaterThan(sordo.vx));
  });

  test('el ángulo no sale del rango del mobile', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final jugador = session.state.player1..mobile = 'michilaser';
    CatalogoMobiles.fijarAnguloRelativo(jugador, 45);

    for (var i = 0; i < 40; i++) {
      session.apply(const AdjustAngle(playerId: PlayerId.player1, deltaDeg: 1));
    }

    expect(CatalogoMobiles.anguloRelativo(jugador), lessThanOrEqualTo(45));
    expect(CatalogoMobiles.anguloRelativo(jugador), greaterThanOrEqualTo(0));
  });

  test('la stamina se gasta al caminar', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.apply(const Move(playerId: PlayerId.player1, direction: 1));
    for (var i = 0; i < 40; i++) {
      session.apply(const Tick());
    }
    expect(session.state.player1.walkedThisTurn, greaterThan(0));
  });

  test('curar sube la vida sin pasar del máximo', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.state.player1.hp = 100;
    session.apply(const UseItem(playerId: PlayerId.player1, item: 2));
    expect(session.state.player1.hp, 350);
    session.state.player1.hp = GameConfig.maxHp;
    session.apply(const UseItem(playerId: PlayerId.player1, item: 2));
    expect(session.state.player1.hp, GameConfig.maxHp);
  });

  test('el rebotón conserva rebotes y el rayo no usa gravedad', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.apply(const SelectShot(playerId: PlayerId.player1, shot: 2));
    session.apply(const Fire(playerId: PlayerId.player1));
    expect(session.state.projectile!.bouncesLeft, 2);

    session.state.player1.mobile = 'michilaser';
    session.apply(const SelectShot(playerId: PlayerId.player1, shot: 3));
    // El SS del ovillotanque ya está en vuelo; este caso mira la tabla.
    final rayo = CatalogoMobiles.michilaser.tiro(3);
    expect(rayo.rayo, isTrue);
    expect(rayo.factorViento, 0);
    expect(CatalogoMobiles.pezcohete.tiro(2).proyectiles, 3);
    expect(CatalogoMobiles.pezcohete.tiro(3).perfora, greaterThan(0));
    expect(CatalogoMobiles.cajapulta.tiro(3).inmoviliza, isTrue);
  });

  test('un snapshot viejo sin mobile sigue leyéndose', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.state.player1.applyJson({
      'id': 0,
      'hp': 80,
      'x': 10,
      'y': 20,
    });
    expect(session.state.player1.mobile, 'ovillotanque');
    expect(session.state.player1.hp, 80);
  });

  test('el cascabel del Gatélite abre un cráter por rayo', () {
    final session = LocalGameSession(
      openingPlayer: PlayerId.player1,
      seats: const [
        MatchSeat(id: PlayerId.player1, team: 0, mobile: 'gatelite'),
        MatchSeat(id: PlayerId.player2, team: 1),
      ],
    );
    expect(CatalogoMobiles.gatelite.tiro(1).rayos, 1);
    expect(CatalogoMobiles.gatelite.tiro(2).rayos, 3);
    expect(CatalogoMobiles.gatelite.tiro(3).dano, 420);
    session.apply(const SelectShot(playerId: PlayerId.player1, shot: 2));
    session.apply(const Fire(playerId: PlayerId.player1));
    expect(session.state.projectile!.rayos, 3);
    for (var i = 0; i < 900 && session.state.phase == TurnPhase.projectileFlight; i++) {
      session.apply(const Tick());
    }
    expect(session.state.phase, isNot(TurnPhase.projectileFlight));
    expect(session.state.carves.length, greaterThanOrEqualTo(3));
    expect(session.state.explosion?.rayos ?? 0, 3);
  });

  test('con SS libre el tiro 3 se elige desde el primer turno', () {
    final session = LocalGameSession(
      openingPlayer: PlayerId.player1,
      ssSiempre: true,
    );
    session.apply(const SelectShot(playerId: PlayerId.player1, shot: 3));
    expect(session.state.player1.selectedShot, 3);
    expect(session.state.ssSiempre, isTrue);
  });

  test('el SS no se elige hasta juntar daño', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.apply(const SelectShot(playerId: PlayerId.player1, shot: 3));
    expect(session.state.player1.selectedShot, 1);
    session.state.player1.ssCharge = GameConfig.ssUmbral;
    session.apply(const SelectShot(playerId: PlayerId.player1, shot: 3));
    expect(session.state.player1.selectedShot, 3);
  });

  test('un solo ítem por turno', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.state.player1
      ..hp = 100
      ..items[2] = 2;
    session.apply(const UseItem(playerId: PlayerId.player1, item: 2));
    session.apply(const UseItem(playerId: PlayerId.player1, item: 2));
    expect(session.state.player1.hp, 350);
    expect(session.state.player1.items[2], 1);
  });

  test('el teletransporte cae en el suelo del punto elegido', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final antes = session.state.player1.x;
    session.apply(const UseItem(playerId: PlayerId.player1, item: 1, x: 700, y: 40));
    expect(session.state.player1.x, isNot(antes));
    expect(session.state.player1.x, closeTo(700, 1));
    final suelo = session.state.terrain.surfaceYNear(700, 40, maxClimb: 6);
    expect(session.state.player1.y, closeTo(suelo - GameConfig.playerRadius, 0.1));
  });

  test('el disparo doble deja otro tiro del mismo jugador', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.apply(const UseItem(playerId: PlayerId.player1, item: 0));
    session.apply(const Fire(playerId: PlayerId.player1));
    expect(session.state.rafaga, isEmpty);
    _hastaQuieto(session);
    expect(session.state.phase, TurnPhase.idleTurn);
    expect(session.state.activePlayerId, PlayerId.player1);
    expect(session.state.player1.doubleShot, isFalse);
  });

  test('con demora repite quien disparó más flojo', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    session.state.turnosPorDemora = true;
    session.apply(const Fire(playerId: PlayerId.player1, powerFraction: 1));
    _hastaQuieto(session);
    expect(session.state.activePlayerId, PlayerId.player2);
    session.apply(const Fire(playerId: PlayerId.player2, powerFraction: 0));
    _hastaQuieto(session);
    expect(session.state.activePlayerId, PlayerId.player2);
  });
}

void _hastaQuieto(LocalGameSession session) {
  for (var i = 0; i < 1200 && session.state.phase != TurnPhase.idleTurn; i++) {
    session.apply(const Tick());
  }
}

ProjectileState _bala({required double factor}) {
  return ProjectileState(
    x: 0,
    y: 0,
    vx: 100,
    vy: 0,
    owner: PlayerId.player1,
    windFactor: factor,
    gravityScale: 0,
  );
}
