import 'dart:math' as math;

import '../../config/game_config.dart';
import '../models/game_state.dart';
import '../models/player_state.dart';
import '../models/terrain_mask.dart';

/// Daño por explosión (caída lineal) y muerte por caer del mapa.
class DamageSystem {
  double damageAt({
    required double distance,
    required double radius,
    double? maxDamage,
  }) {
    if (radius <= 0 || distance >= radius) {
      return 0;
    }
    final techo = maxDamage ?? GameConfig.maxExplosionDamage;
    return techo * (1 - distance / radius);
  }

  void applyExplosion(
    GameState state, {
    required double x,
    required double y,
    required double radius,
    double? maxDamage,
    PlayerId? attacker,
    bool immobilize = false,
  }) {
    for (final player in state.players) {
      if (!player.isAlive) {
        continue;
      }
      final dx = player.x - x;
      final dy = player.y - y;
      final distance = math.sqrt(dx * dx + dy * dy);
      var damage = damageAt(
        distance: distance,
        radius: radius,
        maxDamage: maxDamage,
      );
      if (damage <= 0) {
        continue;
      }
      if (player.shieldTurns > 0) {
        damage *= 0.5;
      }
      player.hp = (player.hp - damage).clamp(0, GameConfig.maxHp);
      player.ssCharge += damage;
      if (immobilize) {
        player.immobilizedTurns = math.max(player.immobilizedTurns, 1);
      }
      final origen = attacker == null ? null : state.tryPlayerById(attacker);
      if (origen != null && origen.id != player.id) {
        origen.damageDealt += damage;
        origen.ssCharge += damage;
        origen.shotsHit += 1;
      }
    }
  }

  void applyFallDeath(PlayerState player, TerrainMask terrain) {
    if (player.y > terrain.height + GameConfig.playerRadius) {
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
