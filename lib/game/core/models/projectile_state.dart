import 'player_state.dart';

/// Proyectil en vuelo. `null` en [GameState] cuando no hay disparo activo.
class ProjectileState {
  ProjectileState({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.owner,
  });

  double x;
  double y;
  double vx;
  double vy;
  final PlayerId owner;
}
