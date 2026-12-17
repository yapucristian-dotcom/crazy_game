import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/config/game_config.dart';
import 'package:crazy_game/game/core/aim/trajectory_preview.dart';
import 'package:crazy_game/game/core/events/game_event.dart';
import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/models/terrain_mask.dart';
import 'package:crazy_game/game/core/session/local_game_session.dart';

void main() {
  test('launchFrom sale de la punta del cañón con la potencia dada', () {
    final launch = TrajectoryPreview.launchFrom(
      x: 80,
      y: 200,
      angleRad: GameConfig.degToRad(45),
    );

    expect(launch.x, closeTo(80 + GameConfig.barrelLength * 0.7071, 0.2));
    expect(launch.y, closeTo(200 - GameConfig.barrelLength * 0.7071, 0.2));
    expect(launch.vx, closeTo(GameConfig.firePower * 0.7071, 0.5));
    expect(launch.vy, closeTo(-GameConfig.firePower * 0.7071, 0.5));
  });

  test('Fire usa la misma cinemática que el preview', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final player = session.state.player1;
    final launch = TrajectoryPreview.launchFrom(
      x: player.x,
      y: player.y,
      angleRad: player.angleRad,
    );

    session.apply(const Fire(playerId: PlayerId.player1));

    expect(session.state.projectile!.x, closeTo(launch.x, 0.001));
    expect(session.state.projectile!.y, closeTo(launch.y, 0.001));
    expect(session.state.projectile!.vx, closeTo(launch.vx, 0.001));
    expect(session.state.projectile!.vy, closeTo(launch.vy, 0.001));
  });

  test('sample solo marca el arranque, no el impacto', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final player = session.state.player1
      ..x = 220
      ..y = session.state.terrain.surfaceYNear(220, 154, maxClimb: 6) -
          GameConfig.playerRadius
      ..facing = 1
      ..angleRad = GameConfig.degToRad(45);
    final dots = TrajectoryPreview.sample(
      player: player,
      terrain: session.state.terrain,
    );

    expect(dots.length, TrajectoryPreview.maxDots);
    expect(dots.first.x, greaterThan(player.x));
    expect(dots.first.y, lessThan(player.y));
    expect(dots.last.x, greaterThan(dots.first.x));
    expect(dots.last.x, lessThan(player.x + 160));
    expect(
      session.state.terrain.isSolidAt(dots.last.x, dots.last.y),
      isFalse,
    );
  });

  test('sample no llega al suelo en un disparo largo', () {
    final terrain = TerrainMask.flatGround(
      width: GameConfig.worldWidth,
      height: GameConfig.worldHeight,
      groundTopY: 280,
    );
    final player = PlayerState(
      id: PlayerId.player1,
      x: 80,
      y: 280 - GameConfig.playerRadius,
      hp: 100,
      angleRad: GameConfig.degToRad(45),
      facing: 1,
    );

    final dots = TrajectoryPreview.sample(player: player, terrain: terrain);
    expect(dots.length, TrajectoryPreview.maxDots);
    expect(dots.last.y, lessThan(270));
  });

  test('el viento empuja el arranque hacia un lado', () {
    final terrain = TerrainMask.flatGround(
      width: GameConfig.worldWidth,
      height: GameConfig.worldHeight,
      groundTopY: 300,
    );
    final player = PlayerState(
      id: PlayerId.player1,
      x: 200,
      y: 180,
      hp: 100,
      angleRad: GameConfig.degToRad(80),
      facing: 1,
    );
    final quieto = TrajectoryPreview.sample(player: player, terrain: terrain);
    final conViento = TrajectoryPreview.sample(
      player: player,
      terrain: terrain,
      wind: 40,
    );
    expect(conViento.last.x, greaterThan(quieto.last.x));
  });
}
