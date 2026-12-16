import '../../config/game_config.dart';

/// Explosión activa. El daño se calcula en el paso 9.
class ExplosionState {
  ExplosionState({
    required this.x,
    required this.y,
    required this.radius,
  });

  final double x;
  final double y;
  final double radius;
  double age = 0;

  double get progress =>
      (age / GameConfig.explosionDuration).clamp(0.0, 1.0);

  bool get isDone => age >= GameConfig.explosionDuration;
}
