import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/config/game_config.dart';
import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/session/local_game_session.dart';
import 'package:crazy_game/game/core/systems/damage_system.dart';

void main() {
  final damage = DamageSystem();

  test('el daño es máximo en el centro y cero en el borde', () {
    expect(
      damage.damageAt(distance: 0, radius: GameConfig.explosionRadius),
      GameConfig.maxExplosionDamage,
    );
    expect(
      damage.damageAt(
        distance: GameConfig.explosionRadius,
        radius: GameConfig.explosionRadius,
      ),
      0,
    );
    expect(
      damage.damageAt(
        distance: GameConfig.explosionRadius / 2,
        radius: GameConfig.explosionRadius,
      ),
      closeTo(GameConfig.maxExplosionDamage / 2, 0.01),
    );
  });

  test('applyExplosion hiere al jugador en el epicentro', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final target = session.state.player2;

    damage.applyExplosion(
      session.state,
      x: target.x,
      y: target.y,
      radius: GameConfig.explosionRadius,
    );

    expect(target.hp, closeTo(GameConfig.maxHp - GameConfig.maxExplosionDamage, 0.01));
    expect(session.state.player1.hp, GameConfig.maxHp);
  });

  test('gana el equipo que sigue en pie, no un solo gato', () {
    final session = LocalGameSession(
      seats: const [
        MatchSeat(id: PlayerId.player1, team: 0),
        MatchSeat(id: PlayerId.player3, team: 0),
        MatchSeat(id: PlayerId.player5, team: 1),
        MatchSeat(id: PlayerId.player6, team: 1),
      ],
    );
    session.state.playerById(PlayerId.player5).hp = 0;
    session.state.playerById(PlayerId.player6).hp = 0;

    final result = damage.evaluate(session.state);
    expect(result.gameOver, isTrue);
    expect(session.state.playerById(result.winner!).team, 0);
  });
}
