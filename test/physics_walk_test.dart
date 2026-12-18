import 'package:crazy_game/game/assets/cargar_mapa.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/config/game_config.dart';
import 'package:crazy_game/game/core/models/mobile_catalogo.dart';
import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/models/terrain_mask.dart';
import 'package:crazy_game/game/core/systems/physics_system.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Se puede caminar debajo del techo central', () {
    final terrain = TerrainMask.valleyIsland(
      width: GameConfig.worldWidth,
      height: GameConfig.worldHeight,
    );
    final physics = PhysicsSystem();
    final under = terrain.surfaceYNear(500, 268, maxClimb: 6);
    final player = PlayerState(
      id: PlayerId.player1,
      x: 500,
      y: under - GameConfig.playerRadius,
      hp: 100,
      angleRad: 0.8,
      facing: 1,
    );

    for (var i = 0; i < 40; i++) {
      physics.walk(player, terrain, 1);
      physics.applyGravity(player, terrain);
    }

    expect(player.x, greaterThan(540));
    expect(player.y, greaterThan(230));
    expect(
      terrain.surfaceYNear(player.x.round(), player.y, maxClimb: 6),
      greaterThan(240),
    );
  });

  test('Se puede caminar sobre el techo central', () {
    final terrain = TerrainMask.valleyIsland(
      width: GameConfig.worldWidth,
      height: GameConfig.worldHeight,
    );
    final physics = PhysicsSystem();
    final roof = terrain.surfaceYNear(600, 176, maxClimb: 6);
    final player = PlayerState(
      id: PlayerId.player1,
      x: 600,
      y: roof - GameConfig.playerRadius,
      hp: 100,
      angleRad: 0.8,
      facing: 1,
    );

    for (var i = 0; i < 20; i++) {
      physics.walk(player, terrain, 1);
      physics.applyGravity(player, terrain);
    }

    expect(player.x, greaterThan(630));
    expect(player.y, lessThan(200));
  });

  test('Al girar se espeja la mira y también sin cupo de pasos', () {
    final terrain = TerrainMask.valleyIsland(
      width: GameConfig.worldWidth,
      height: GameConfig.worldHeight,
    );
    final physics = PhysicsSystem();
    final player = PlayerState(
      id: PlayerId.player1,
      x: 220,
      y: 144,
      hp: 100,
      angleRad: GameConfig.degToRad(45),
      facing: 1,
    );

    physics.face(player, -1);
    expect(player.facing, -1);
    expect(GameConfig.radToDeg(player.angleRad), closeTo(135, 0.01));

    physics.face(player, 1);
    expect(player.facing, 1);
    expect(GameConfig.radToDeg(player.angleRad), closeTo(45, 0.01));

    player.walkedThisTurn = GameConfig.walkBudgetPerTurn;
    final x = player.x;
    physics.face(player, -1);
    expect(physics.walk(player, terrain, -1), isFalse);
    expect(player.x, x);
    expect(player.facing, -1);
    expect(GameConfig.radToDeg(player.angleRad), closeTo(135, 0.01));
  });

  test('En una cuesta el cuerpo se inclina y el arco de tiro gira con ella', () {
    final terreno = TerrainMask(width: 80, height: 80);
    for (var x = 0; x < 80; x++) {
      final techo = 50 - x ~/ 2;
      for (var y = techo; y < 80; y++) {
        terreno.setSolid(x, y, true);
      }
    }
    final suelo = terreno.surfaceYNear(40, 40, maxClimb: 6);
    final jugador = PlayerState(
      id: PlayerId.player1,
      x: 40,
      y: suelo - GameConfig.playerRadius,
      hp: 100,
      angleRad: GameConfig.degToRad(45),
      facing: 1,
    );
    final fisica = PhysicsSystem();
    fisica.asentarPendiente(jugador, terreno);

    expect(jugador.pendiente, lessThan(-0.2));
    expect(CatalogoMobiles.anguloUniversal(jugador), greaterThan(55));

    fisica.face(jugador, -1);
    expect(CatalogoMobiles.anguloUniversal(jugador), lessThan(40));
  });

  test('En el borde del cañón se puede volver a subir', () async {
    final suelo = await CargarMapa.suelo('bahia_bigote');
    final terreno = suelo!.mascara;
    const labio = 665;
    final physics = PhysicsSystem();
    final jugador = PlayerState(
      id: PlayerId.player2,
      x: labio.toDouble(),
      y: terreno.surfaceYAt(labio) - GameConfig.playerRadius,
      hp: GameConfig.maxHp,
      angleRad: 0.8,
      facing: -1,
    );
    final inicio = jugador.x;

    for (var i = 0; i < 40; i++) {
      physics.walk(jugador, terreno, -1);
      physics.applyGravity(jugador, terreno);
    }

    expect(jugador.x, lessThan(inicio - 30));
    expect(
      terreno.surfaceYAt(jugador.x.round()),
      lessThan(terreno.surfaceYAt(labio)),
    );
  });
}
