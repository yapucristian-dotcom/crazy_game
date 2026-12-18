import 'player_state.dart';

/// Proyectil en vuelo. `null` en [GameState] cuando no hay disparo activo.
class ProjectileState {
  ProjectileState({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.owner,
    this.windFactor = 1,
    this.gravityScale = 1,
    this.bouncesLeft = 0,
    this.pierceLeft = 0,
    this.beam = false,
    this.immobilize = false,
    this.damage = 0,
    this.radius = 0,
    this.splitAt = 0,
    this.splitInto = 0,
    this.age = 0,
    this.shot = 1,
    this.rayos = 0,
  });

  double x;
  double y;
  double vx;
  double vy;
  final PlayerId owner;
  double windFactor;
  double gravityScale;
  int bouncesLeft;
  double pierceLeft;
  bool beam;
  bool immobilize;
  double damage;
  double radius;
  int splitAt;
  int splitInto;
  int age;
  int shot;
  int rayos;

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
        'vx': vx,
        'vy': vy,
        'owner': owner.slot,
        'shot': shot,
        'wind': windFactor,
        'grav': gravityScale,
        'bounce': bouncesLeft,
        'pierce': pierceLeft,
        'beam': beam,
        'root': immobilize,
        'dmg': damage,
        'r': radius,
        'splitAt': splitAt,
        'split': splitInto,
        'age': age,
        'rays': rayos,
      };

  factory ProjectileState.fromJson(Map<String, dynamic> json) {
    return ProjectileState(
      x: (json['x'] as num?)?.toDouble() ?? 0,
      y: (json['y'] as num?)?.toDouble() ?? 0,
      vx: (json['vx'] as num?)?.toDouble() ?? 0,
      vy: (json['vy'] as num?)?.toDouble() ?? 0,
      owner: PlayerId.fromSlot((json['owner'] as num?)?.toInt() ?? 0),
      windFactor: (json['wind'] as num?)?.toDouble() ?? 1,
      gravityScale: (json['grav'] as num?)?.toDouble() ?? 1,
      bouncesLeft: (json['bounce'] as num?)?.toInt() ?? 0,
      pierceLeft: (json['pierce'] as num?)?.toDouble() ?? 0,
      beam: json['beam'] == true,
      immobilize: json['root'] == true,
      damage: (json['dmg'] as num?)?.toDouble() ?? 0,
      radius: (json['r'] as num?)?.toDouble() ?? 0,
      splitAt: (json['splitAt'] as num?)?.toInt() ?? 0,
      splitInto: (json['split'] as num?)?.toInt() ?? 0,
      age: (json['age'] as num?)?.toInt() ?? 0,
      shot: (json['shot'] as num?)?.toInt() ?? 1,
      rayos: (json['rays'] as num?)?.toInt() ?? 0,
    );
  }
}
