import '../../config/game_config.dart';
import '../models/explosion_state.dart';
import '../models/game_state.dart';
import '../models/player_state.dart';
import '../models/semilla_viento.dart';
import '../models/turn_phase.dart';

/// Transiciones de fase. No calcula física ni daño.
class TurnSystem {
  void beginProjectileFlight(GameState state) {
    state.phase = TurnPhase.projectileFlight;
  }

  void beginExplosion(
    GameState state, {
    required double x,
    required double y,
    double? radius,
    int rayos = 0,
  }) {
    state.projectile = null;
    state.rafaga.clear();
    state.phase = TurnPhase.explosion;
    state.explosion = ExplosionState(
      x: x,
      y: y,
      radius: radius ?? GameConfig.explosionRadius,
      rayos: rayos,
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
    state.rafaga.clear();
    state.explosion = null;
    state.winner = winner;
    state.winningTeam = winner == null
        ? null
        : state.tryPlayerById(winner)?.team;
    state.phase = TurnPhase.gameOver;
  }

  /// Rotación simple, o por demora si la sala lo activó.
  void switchTurn(GameState state) {
    state.projectile = null;
    state.rafaga.clear();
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
    if (state.turnosPorDemora) {
      final actor = state.tryPlayerById(state.activePlayerId);
      if (actor != null && actor.isAlive) {
        actor.demora += 10 + (actor.lastPower ?? 0.5) * 50;
      }
      var siguiente = alive.first;
      var menor = state.playerById(siguiente).demora;
      for (final id in alive.skip(1)) {
        final demora = state.playerById(id).demora;
        if (demora < menor) {
          menor = demora;
          siguiente = id;
        }
      }
      beginIdleTurn(state, siguiente);
      return;
    }
    final current = alive.indexOf(state.activePlayerId);
    final next = alive[(current + 1) % alive.length];
    beginIdleTurn(state, next);
  }

  void beginIdleTurn(GameState state, PlayerId id) {
    state.activePlayerId = id;
    state.turnIndex += 1;
    state.wind = SemillaViento.aceleracion(state.semilla, state.turnIndex);
    for (final player in state.players) {
      player.walkedThisTurn = 0;
      player.windBlock = false;
      player.doubleShot = false;
      player.powerBoost = false;
      player.itemUsado = false;
      if (player.shieldTurns > 0) {
        player.shieldTurns -= 1;
      }
      player.rootedNow = player.id == id && player.immobilizedTurns > 0;
      if (player.rootedNow) {
        player.immobilizedTurns = 0;
      }
    }
    state.phase = TurnPhase.idleTurn;
    state.turnStartedTick = state.tick;
  }
}
