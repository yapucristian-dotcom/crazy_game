import 'dart:math' as math;

import '../../config/game_config.dart';
import '../models/game_state.dart';
import '../models/player_state.dart';

/// Daño por explosión (caída lineal) y muerte por caer del mapa.
class DamageSystem {
  double damageAt({required double distance, required double radius}) {
    if (radius <= 0 || distance >= radius) {
      return 0;
    }
    return GameConfig.maxExplosionDamage * (1 - distance / radius);
  }

  void applyExplosion(
    GameState state, {
    required double x,
    required double y,
    required double radius,
  }) {
    for (final player in state.players) {
      if (!player.isAlive) {
        continue;
      }
      final dx = player.x - x;
      final dy = player.y - y;
      final distance = math.sqrt(dx * dx + dy * dy);
      final damage = damageAt(distance: distance, radius: radius);
      if (damage > 0) {
        player.hp = (player.hp - damage).clamp(0, GameConfig.maxHp);
      }
    }
  }

  void applyFallDeath(PlayerState player) {
    if (player.y > GameConfig.worldHeight + GameConfig.playerRadius) {
      player.hp = 0;
    }
  }

  /// Si la partida debe terminar: [gameOver] y el ganador (null = empate).
  ({bool gameOver, PlayerId? winner}) evaluate(GameState state) {
    final vivos = state.players.where((player) => player.isAlive).toList();
    if (vivos.isEmpty) {
      return (gameOver: true, winner: null);
    }
    final equipos = vivos.map((player) => player.team).toSet();
    if (equipos.length >= 2) {
      return (gameOver: false, winner: null);
    }
    return (gameOver: true, winner: vivos.first.id);
  }
}
