import '../../config/game_config.dart';
import '../models/game_state.dart';
import '../models/turn_phase.dart';

/// Dónde debe mirar la cámara. Sin Flame: el componente solo aplica el offset.
class ShotCameraAim {
  ShotCameraAim._();

  static const double zoom = 1.0;
  static const double lerpPerSecond = 8;
  static const double shakeSeconds = 0.22;
  static const double shakePixels = 5.5;

  static ({double x, double y}) lookTarget(
    GameState state, {
    double? balaX,
    double? balaY,
  }) {
    switch (state.phase) {
      case TurnPhase.projectileFlight:
        if (balaX != null && balaY != null) {
          return (x: balaX, y: balaY);
        }
        final shot = state.projectile;
        if (shot != null) {
          return (x: shot.x, y: shot.y);
        }
      case TurnPhase.explosion:
        final boom = state.explosion;
        if (boom != null) {
          return (x: boom.x, y: boom.y);
        }
      case TurnPhase.idleTurn:
      case TurnPhase.aftermath:
      case TurnPhase.checkWinner:
      case TurnPhase.gameOver:
        break;
    }
    final focus = state.winner != null
        ? state.playerById(state.winner!)
        : state.activePlayer;
    return (x: focus.x, y: focus.y);
  }

  static double halfViewW([double z = zoom]) => GameConfig.viewWidth / (2 * z);
  static double halfViewH([double z = zoom]) => GameConfig.viewHeight / (2 * z);

  static double minX([double z = zoom]) => halfViewW(z);
  static double maxX([double z = zoom, int? mundoAncho]) =>
      (mundoAncho ?? GameConfig.worldWidth) - halfViewW(z);
  static double minY([double z = zoom]) => halfViewH(z);
  static double maxY([double z = zoom, int? mundoAlto]) =>
      (mundoAlto ?? GameConfig.worldHeight) - halfViewH(z);

  static double clampX(double x, [double z = zoom, int? mundoAncho]) {
    final lo = minX(z);
    final hi = maxX(z, mundoAncho);
    if (lo >= hi) {
      return (mundoAncho ?? GameConfig.worldWidth) / 2;
    }
    return x.clamp(lo, hi);
  }

  static double clampY(double y, [double z = zoom, int? mundoAlto]) {
    final lo = minY(z);
    final hi = maxY(z, mundoAlto);
    if (lo >= hi) {
      return (mundoAlto ?? GameConfig.worldHeight) / 2;
    }
    return y.clamp(lo, hi);
  }
}
