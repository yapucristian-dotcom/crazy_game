import '../../config/game_config.dart';
import '../models/explosion_state.dart';
import '../models/game_state.dart';
import '../models/player_state.dart';
import '../models/turn_phase.dart';

/// Transiciones de fase. No calcula física ni daño.
class TurnSystem {
  void beginProjectileFlight(GameState state) {
    state.phase = TurnPhase.projectileFlight;
  }

  void beginExplosion(GameState state, {required double x, required double y}) {
    state.projectile = null;
    state.phase = TurnPhase.explosion;
    state.explosion = ExplosionState(
      x: x,
      y: y,
      radius: GameConfig.explosionRadius,
    );
  }

  void advanceExplosion(GameState state, double dt) {
    state.explosion?.age += dt;
  }

  void beginAftermath(GameState state) {
    state.projectile = null;
    state.explosion = null;
    state.aftermathAge = 0;
    state.phase = TurnPhase.aftermath;
  }

  void advanceAftermath(GameState state, double dt) {
    state.aftermathAge += dt;
  }

  void declareGameOver(GameState state, PlayerId? winner) {
    state.projectile = null;
    state.explosion = null;
    state.winner = winner;
    state.phase = TurnPhase.gameOver;
  }

  void switchTurn(GameState state) {
    state.projectile = null;
    state.explosion = null;
    final order = state.turnOrder.isNotEmpty
        ? state.turnOrder
        : [for (final player in state.players) player.id];
    final alive = [
      for (final id in order)
        if (state.tryPlayerById(id)?.isAlive == true) id,
    ];
    if (alive.isEmpty) {
      state.phase = TurnPhase.idleTurn;
      return;
    }
    final current = alive.indexOf(state.activePlayerId);
    final next = alive[(current + 1) % alive.length];
    beginIdleTurn(state, next);
  }

  void beginIdleTurn(GameState state, PlayerId id) {
    state.activePlayerId = id;
    for (final player in state.players) {
      player.walkedThisTurn = 0;
    }
    state.phase = TurnPhase.idleTurn;
    state.turnStartedTick = state.tick;
  }
}
