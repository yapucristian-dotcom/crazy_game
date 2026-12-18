import '../../config/game_config.dart';
import 'fire_power.dart';

/// Identificador estable de asiento (0-7). El equipo vive en [PlayerState].
enum PlayerId {
  player1,
  player2,
  player3,
  player4,
  player5,
  player6,
  player7,
  player8;

  int get slot => index;

  static PlayerId fromSlot(int slot) {
    if (slot < 0 || slot >= values.length) {
      throw ArgumentError.value(slot, 'slot');
    }
    return values[slot];
  }
}

/// Asiento de una partida (local o en red).
class MatchSeat {
  const MatchSeat({
    required this.id,
    required this.team,
    this.name,
    this.mobile = 'ovillotanque',
    this.coraza = false,
  });

  final PlayerId id;
  final int team;
  final String? name;
  final String mobile;
  final bool coraza;
}

/// Estado mutable de un personaje. Lo mutan los sistemas, no los componentes.
class PlayerState {
  PlayerState({
    required this.id,
    required this.x,
    required this.y,
    required this.hp,
    required this.angleRad,
    required this.facing,
    this.pendiente = 0,
    this.team = 0,
    this.displayName,
    this.walking = false,
    this.walkedThisTurn = 0,
    this.firePower = FirePower.medium,
    this.speechText,
    this.speechUntilTick = 0,
    this.mobile = 'ovillotanque',
    this.coraza = false,
    this.selectedShot = 1,
    this.lastPower,
    List<int>? items,
    this.ssCharge = 0,
    this.damageDealt = 0,
    this.shotsFired = 0,
    this.shotsHit = 0,
    this.immobilizedTurns = 0,
    this.rootedNow = false,
    this.shieldTurns = 0,
    this.windBlock = false,
    this.doubleShot = false,
    this.powerBoost = false,
    this.itemUsado = false,
    this.demora = 0,
  }) : items = items ?? List<int>.filled(6, 1);

  final PlayerId id;
  int team;
  String? displayName;
  double x;
  double y;
  double hp;

  /// 0 = derecha, π = izquierda. El cañón apunta hacia arriba entre esos extremos.
  double angleRad;

  /// Giro del suelo bajo los pies, en radianes de pantalla (positivo = horario).
  /// Cuesta arriba a la derecha sale negativo. El cuerpo y el arco de tiro
  /// se apoyan en este valor.
  double pendiente;

  /// 1 = mira a la derecha, -1 = mira a la izquierda.
  int facing;

  /// True mientras el jugador del turno mantiene Move ≠ 0. Solo para pintar.
  bool walking;

  /// Distancia caminada en este turno (se resetea al cambiar de turno).
  double walkedThisTurn;

  FirePower firePower;

  /// Fracción 0..1 de la barra continua. Si es null manda [firePower]
  /// (modo niveles). La fija la barra al cargar y viaja con el Fire.
  double? firePowerFraction;

  String? speechText;
  int speechUntilTick;

  /// Id del catálogo: ovillotanque, pezcohete, cajapulta, michilaser o gatelite.
  String mobile;

  /// Casco y peto de la Coraza Michiplata. Solo cambia el dibujo.
  bool coraza;
  int selectedShot;
  double? lastPower;
  final List<int> items;
  double ssCharge;
  double damageDealt;
  int shotsFired;
  int shotsHit;
  int immobilizedTurns;
  bool rootedNow;
  int shieldTurns;
  bool windBlock;
  bool doubleShot;
  bool powerBoost;

  /// Ya gastó el ítem de este turno. El inventario puede seguir teniendo más.
  bool itemUsado;

  /// Segundos de espera acumulados cuando el turno es por demora.
  double demora;

  /// Velocidad con la que sale el próximo disparo, sea por barra o por nivel.
  double get launchSpeed {
    final fraction = firePowerFraction;
    return fraction != null ? FirePower.speedFor(fraction) : firePower.speed;
  }

  bool get isAlive => hp > 0;

  String get tag =>
      (displayName != null && displayName!.isNotEmpty) ? displayName! : id.shortLabel;

  bool isSpeakingAt(int tick) =>
      speechText != null &&
      speechText!.isNotEmpty &&
      tick < speechUntilTick;

  void clearSpeech() {
    speechText = null;
    speechUntilTick = 0;
  }

  bool isAllyOf(PlayerState other) => team == other.team;

  Map<String, dynamic> toJson() => {
        'id': id.slot,
        'team': team,
        'name': displayName,
        'x': GameConfig.netRound(x),
        'y': GameConfig.netRound(y),
        'hp': hp,
        // Cuatro decimales de radian son seis milesimas de grado: de sobra
        // para que la mira se vea igual en las dos pantallas.
        'angle': GameConfig.netRound(angleRad, places: 4),
        'slope': GameConfig.netRound(pendiente, places: 4),
        'facing': facing,
        'walking': walking,
        'walked': walkedThisTurn,
        'power': firePower.name,
        'powerPct': firePowerFraction == null
            ? null
            : GameConfig.netRound(firePowerFraction!, places: 3),
        'speech': speechText,
        'speechUntil': speechUntilTick,
        'mobile': mobile,
        'coraza': coraza,
        'shot': selectedShot,
        'lastPower': lastPower,
        'items': items,
        'ssCharge': ssCharge,
        'dealt': damageDealt,
        'fired': shotsFired,
        'hits': shotsHit,
        'root': immobilizedTurns,
        'shield': shieldTurns,
        'windBlock': windBlock,
        'doubleShot': doubleShot,
        'boost': powerBoost,
        'itemUsed': itemUsado,
        'delay': demora,
      };

  /// [conservarPose] deja intactas posicion y mira. Lo usa el invitado con su
  /// propio gato mientras predice: el snapshot del anfitrion llega con un
  /// viaje de red de retraso y aplicarlo lo haria retroceder a cada paso.
  /// [conservarPotencia] evita que un snapshot viejo pise el LEVE/MEDIO/FUERTE
  /// que el jugador acaba de elegir en su propio boton.
  void applyJson(
    Map<String, dynamic> json, {
    bool conservarPose = false,
    bool conservarPotencia = false,
  }) {
    team = (json['team'] as num?)?.toInt() ?? team;
    final name = json['name'];
    if (name is String && name.isNotEmpty) {
      displayName = name;
    }
    hp = (json['hp'] as num?)?.toDouble() ?? hp;
    if (!conservarPose) {
      x = (json['x'] as num?)?.toDouble() ?? x;
      y = (json['y'] as num?)?.toDouble() ?? y;
      angleRad = (json['angle'] as num?)?.toDouble() ?? angleRad;
      pendiente = (json['slope'] as num?)?.toDouble() ?? pendiente;
      facing = (json['facing'] as num?)?.toInt() ?? facing;
      walking = json['walking'] == true;
      walkedThisTurn = (json['walked'] as num?)?.toDouble() ?? walkedThisTurn;
    }
    final power = json['power'];
    if (power is String && !conservarPotencia) {
      firePower = FirePower.values.firstWhere(
        (item) => item.name == power,
        orElse: () => firePower,
      );
    }
    if (!conservarPotencia) {
      // Un anfitrion antiguo no manda powerPct: se queda en niveles.
      final pct = json['powerPct'];
      firePowerFraction = pct is num ? pct.toDouble().clamp(0.0, 1.0) : null;
    }
    speechText = json['speech'] is String ? json['speech'] as String : null;
    speechUntilTick = _jsonInt(json['speechUntil'] ?? json['speech_until']);
    final mobileJson = json['mobile'];
    if (mobileJson is String && mobileJson.isNotEmpty) {
      mobile = mobileJson;
    }
    if (json.containsKey('coraza')) {
      coraza = json['coraza'] == true;
    }
    final shot = json['shot'];
    if (shot is num) {
      selectedShot = shot.toInt().clamp(1, 3);
    }
    final ultimo = json['lastPower'];
    if (ultimo is num) {
      lastPower = ultimo.toDouble();
    }
    final bolsa = json['items'];
    if (bolsa is List) {
      for (var i = 0; i < items.length && i < bolsa.length; i++) {
        final n = bolsa[i];
        if (n is num) {
          items[i] = n.toInt();
        }
      }
    }
    if (json['ssCharge'] is num) {
      ssCharge = (json['ssCharge'] as num).toDouble();
    }
    if (json['dealt'] is num) {
      damageDealt = (json['dealt'] as num).toDouble();
    }
    shotsFired = json['fired'] is num ? (json['fired'] as num).toInt() : shotsFired;
    shotsHit = json['hits'] is num ? (json['hits'] as num).toInt() : shotsHit;
    immobilizedTurns =
        json['root'] is num ? (json['root'] as num).toInt() : immobilizedTurns;
    shieldTurns =
        json['shield'] is num ? (json['shield'] as num).toInt() : shieldTurns;
    if (json.containsKey('windBlock')) {
      windBlock = json['windBlock'] == true;
    }
    if (json.containsKey('doubleShot')) {
      doubleShot = json['doubleShot'] == true;
    }
    if (json.containsKey('boost')) {
      powerBoost = json['boost'] == true;
    }
    if (json.containsKey('itemUsed')) {
      itemUsado = json['itemUsed'] == true;
    }
    if (json['delay'] is num) {
      demora = (json['delay'] as num).toDouble();
    }
  }
}

int _jsonInt(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse('$value') ?? 0;
}

extension PlayerIdLabel on PlayerId {
  String get label => switch (this) {
        PlayerId.player1 => 'JUGADOR 1',
        PlayerId.player2 => 'JUGADOR 2',
        _ => 'JUGADOR ${index + 1}',
      };

  String get shortLabel => 'J${index + 1}';

  /// Solo para 1 vs 1 local y tests: J1 azul, J2 rosa.
  int get team => this == PlayerId.player2 ? 1 : (index < 4 ? 0 : 1);

  bool isAllyOf(PlayerId other) => team == other.team;
}
