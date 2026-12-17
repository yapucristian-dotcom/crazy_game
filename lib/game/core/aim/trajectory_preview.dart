import 'dart:math' as math;

import '../../config/game_config.dart';
import '../models/player_state.dart';
import '../models/terrain_mask.dart';

/// Punto de salida y velocidad inicial del disparo (misma cuenta que Fire).
class LaunchKinematics {
  const LaunchKinematics({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
  });

  final double x;
  final double y;
  final double vx;
  final double vy;
}

/// Calcula el tramo inicial de la parábola. No muta [GameState].
class TrajectoryPreview {
  TrajectoryPreview._();

  /// Solo el arranque: ~0,3 s de vuelo, sin marcar el impacto.
  static const int maxDots = 6;
  static const int ticksPerDot = 3;

  static LaunchKinematics launchFrom({
    required double x,
    required double y,
    required double angleRad,
    double power = GameConfig.firePower,
  }) {
    return LaunchKinematics(
      x: x + math.cos(angleRad) * GameConfig.barrelLength,
      y: y - math.sin(angleRad) * GameConfig.barrelLength,
      vx: power * math.cos(angleRad),
      vy: -power * math.sin(angleRad),
    );
  }

  /// Unos pocos puntos al salir del cañón. No llega al cráter.
  /// [wind] es la aceleración de la sala; el tiro puede ignorarla.
  static List<({double x, double y})> sample({
    required PlayerState player,
    required TerrainMask terrain,
    double wind = 0,
    double windFactor = 1,
    double gravityScale = 1,
    bool rayo = false,
  }) {
    final launch = launchFrom(
      x: player.x,
      y: player.y,
      angleRad: player.angleRad,
      power: player.launchSpeed,
    );
    var x = launch.x;
    var y = launch.y;
    var vx = launch.vx;
    var vy = launch.vy;
    final points = <({double x, double y})>[];
    final dt = GameConfig.tickDt / GameConfig.projectileSubsteps;
    final stepsPerDot = ticksPerDot * GameConfig.projectileSubsteps;

    while (points.length < maxDots) {
      for (var i = 0; i < stepsPerDot; i++) {
        if (!rayo) {
          vy += GameConfig.gravity * gravityScale * dt;
          vx += wind * windFactor * dt;
        }
        x += vx * dt;
        y += vy * dt;
        if (_stops(x, y, terrain)) {
          return points;
        }
      }
      points.add((x: x, y: y));
    }
    return points;
  }

  static bool _stops(double x, double y, TerrainMask terrain) {
    if (x < 0 || x > terrain.width || y < -80 || y > terrain.height) {
      return true;
    }
    return terrain.isSolidAt(x, y);
  }
}
