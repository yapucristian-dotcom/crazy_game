import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/config/game_config.dart';
import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/models/terrain_mask.dart';
import 'package:crazy_game/game/core/systems/physics_system.dart';

void main() {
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
}
