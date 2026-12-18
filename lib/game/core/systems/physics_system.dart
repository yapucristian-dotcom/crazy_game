import 'dart:math' as math;

import '../../config/game_config.dart';
import '../models/game_state.dart';
import '../models/mobile_catalogo.dart';
import '../models/player_state.dart';
import '../models/projectile_state.dart';
import '../models/terrain_mask.dart';

/// Movimiento, gravedad y trayectoria del proyectil.
class PhysicsSystem {
  void applyTick(GameState state, {required int moveDirection}) {
    for (final player in state.players) {
      player.walking = false;
    }
    if (state.isInputAllowed && moveDirection != 0) {
      face(state.activePlayer, moveDirection);
      final moved = walk(state.activePlayer, state.terrain, moveDirection);
      state.activePlayer.walking = moved;
    }
    for (final player in state.players) {
      applyGravity(player, state.terrain);
      asentarPendiente(player, state.terrain);
    }
  }

  /// Espeja el cañón al cambiar de lado: 45° sobre el suelo a un lado
  /// sigue siendo 45° sobre el suelo al otro.
  void face(PlayerState player, int direction) {
    final dir = direction < 0 ? -1 : 1;
    if (player.facing == dir) {
      return;
    }
    final relativo = CatalogoMobiles.anguloRelativo(player);
    player.facing = dir;
    CatalogoMobiles.fijarAnguloRelativo(player, relativo);
  }

  /// Apoya el cuerpo en la cuesta y mueve el arco de tiro con ella.
  /// El ángulo que eligió el jugador (sobre el mobile) no cambia.
  void asentarPendiente(PlayerState player, TerrainMask terrain) {
    final enElAire = _enElAire(player, terrain);
    final nueva = enElAire ? 0.0 : terrain.pendienteEn(player.x, player.y);
    if ((nueva - player.pendiente).abs() < 0.01) {
      return;
    }
    final relativo = CatalogoMobiles.anguloRelativo(player);
    player.pendiente = nueva;
    CatalogoMobiles.fijarAnguloRelativo(player, relativo);
  }

  bool _enElAire(PlayerState player, TerrainMask terrain) {
    final surface = terrain.surfaceYNear(
      player.x.round(),
      player.y,
      maxClimb: GameConfig.maxClimbPx,
    );
    if (surface >= terrain.height) {
      return true;
    }
    final standY = surface - GameConfig.playerRadius;
    return standY - player.y > 2;
  }

  void integrateProjectile(
    ProjectileState projectile,
    double dt, {
    double wind = 0,
  }) {
    projectile.age++;
    if (!projectile.beam) {
      projectile.vy += GameConfig.gravity * projectile.gravityScale * dt;
      projectile.vx += wind * projectile.windFactor * dt;
    }
    final antesX = projectile.x;
    final antesY = projectile.y;
    projectile.x += projectile.vx * dt;
    projectile.y += projectile.vy * dt;
    if (projectile.pierceLeft > 0) {
      final dx = projectile.x - antesX;
      final dy = projectile.y - antesY;
      projectile.pierceLeft -= math.sqrt(dx * dx + dy * dy);
    }
  }

  bool walk(PlayerState player, TerrainMask terrain, int direction) {
    final left = GameConfig.walkBudgetPerTurn - player.walkedThisTurn;
    if (left <= 0) {
      return false;
    }

    final dir = direction < 0 ? -1 : 1;

    final step = math.min(
      GameConfig.playerMoveSpeed * GameConfig.tickDt,
      left,
    );
    if (player.rootedNow) {
      return false;
    }
    final nextX = (player.x + dir * step).clamp(
      GameConfig.playerRadius,
      terrain.width - GameConfig.playerRadius,
    );
    if ((nextX - player.x).abs() < 0.001) {
      return false;
    }

    final surface = terrain.surfaceYNear(
      nextX.round(),
      player.y,
      maxClimb: GameConfig.maxClimbPx,
    );
    if (surface >= terrain.height) {
      player.walkedThisTurn += (nextX - player.x).abs();
      player.x = nextX;
      return true;
    }

    final standY = surface - GameConfig.playerRadius;
    final climb = player.y - standY;
    if (climb > GameConfig.maxStepPx) {
      return false;
    }

    player.walkedThisTurn += (nextX - player.x).abs();
    player.x = nextX;
    // En la cuesta el cuerpo se queda apoyado. Un hueco más hondo que el
    // paso se deja a la gravedad, para poder caer al cañón.
    if (climb >= -GameConfig.maxStepPx) {
      player.y = standY;
    }
    return true;
  }

  void applyGravity(PlayerState player, TerrainMask terrain) {
    final surface = terrain.surfaceYNear(
      player.x.round(),
      player.y,
      maxClimb: GameConfig.maxClimbPx,
    );
    player.y += GameConfig.gravity * GameConfig.tickDt;
    if (surface >= terrain.height) {
      return;
    }
    final standY = surface - GameConfig.playerRadius;
    if (player.y > standY) {
      player.y = standY;
    }
  }
}
