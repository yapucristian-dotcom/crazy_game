import '../../config/game_config.dart';
import '../models/player_state.dart';
import '../models/projectile_state.dart';
import '../models/terrain_mask.dart';

/// Impactos del proyectil. El daño se calcula en el paso 9.
class CollisionSystem {
  bool vanishesWithoutExplosion(ProjectileState projectile) {
    return projectile.x < 0 ||
        projectile.x > GameConfig.worldWidth ||
        projectile.y < -80;
  }

  bool isBelowWorld(ProjectileState projectile) {
    return projectile.y > GameConfig.worldHeight;
  }

  bool projectileHitsTerrain(
    ProjectileState projectile,
    TerrainMask terrain,
  ) {
    return terrain.isSolidAt(projectile.x, projectile.y);
  }

  bool projectileHitsPlayer(
    ProjectileState projectile,
    PlayerState player,
  ) {
    final dx = projectile.x - player.x;
    final dy = projectile.y - player.y;
    final distanceSquared = dx * dx + dy * dy;

    if (projectile.owner == player.id) {
      final safe = GameConfig.projectileOwnerSafeDistance;
      if (distanceSquared < safe * safe) {
        return false;
      }
    }

    final hitRadius = GameConfig.projectileRadius + GameConfig.playerRadius;
    return distanceSquared <= hitRadius * hitRadius;
  }
}
