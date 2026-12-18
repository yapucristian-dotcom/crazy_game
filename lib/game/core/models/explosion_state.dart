import '../../config/game_config.dart';

/// Explosión activa. El daño se calcula en el paso 9.
class ExplosionState {
  ExplosionState({
    required this.x,
    required this.y,
    required this.radius,
    this.rayos = 0,
  });

  final double x;
  final double y;
  final double radius;

  /// Columnas del Michi-Sat. 0 es una explosión normal.
  final int rayos;
  double age = 0;

  double get duracion =>
      rayos > 0 ? GameConfig.rayoSatDuracion : GameConfig.explosionDuration;

  double get progress => (age / duracion).clamp(0.0, 1.0);

  bool get isDone => age >= duracion;
}
