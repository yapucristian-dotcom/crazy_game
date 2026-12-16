import '../../config/game_config.dart';
import 'explosion_state.dart';
import 'player_state.dart';
import 'projectile_state.dart';
import 'terrain_mask.dart';
import 'turn_phase.dart';

/// Una linea del historial de chat. Vive unos segundos y luego se va.
class ChatLine {
  const ChatLine({
    required this.playerId,
    required this.name,
    required this.text,
    required this.untilTick,
  });

  final PlayerId playerId;
  final String name;
  final String text;
  final int untilTick;

  Map<String, dynamic> toJson() => {
        'id': playerId.slot,
        'name': name,
        'text': text,
        'until': untilTick,
      };

  factory ChatLine.fromJson(Map<String, dynamic> json) {
    return ChatLine(
      playerId: PlayerId.fromSlot((json['id'] as num?)?.toInt() ?? 0),
      name: '${json['name'] ?? ''}',
      text: '${json['text'] ?? ''}',
      untilTick: (json['until'] as num?)?.toInt() ?? 0,
    );
  }
}

class TerrainCarve {
  const TerrainCarve({required this.x, required this.y, required this.r});

  final double x;
  final double y;
  final double r;

  Map<String, dynamic> toJson() => {
        'x': GameConfig.netRound(x),
        'y': GameConfig.netRound(y),
        'r': GameConfig.netRound(r),
      };

  factory TerrainCarve.fromJson(Map<String, dynamic> json) {
    return TerrainCarve(
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      r: (json['r'] as num).toDouble(),
    );
  }
}

/// Estado completo de una partida. Lo posee [GameSession]; Flame solo lo lee.
class GameState {
  GameState({
    required this.phase,
    required this.activePlayerId,
    required List<PlayerState> players,
    required this.terrain,
    this.projectile,
    this.explosion,
    this.winner,
    this.tick = 0,
    this.terrainVersion = 0,
    this.aftermathAge = 0,
    this.turnStartedTick = 0,
    List<TerrainCarve>? carves,
    List<ChatLine>? chatLog,
    List<PlayerId>? turnOrder,
  }) : players = List<PlayerState>.of(players),
       carves = List<TerrainCarve>.of(carves ?? const []),
       chatLog = List<ChatLine>.of(chatLog ?? const []),
       turnOrder = List<PlayerId>.of(turnOrder ?? const []);

  TurnPhase phase;
  PlayerId activePlayerId;
  final List<PlayerState> players;
  final TerrainMask terrain;
  ProjectileState? projectile;
  ExplosionState? explosion;
  PlayerId? winner;
  int tick;
  int terrainVersion;
  double aftermathAge;
  int turnStartedTick;
  final List<TerrainCarve> carves;
  final List<ChatLine> chatLog;
  final List<PlayerId> turnOrder;

  PlayerState playerById(PlayerId id) =>
      players.firstWhere((player) => player.id == id);

  PlayerState? tryPlayerById(PlayerId id) {
    for (final player in players) {
      if (player.id == id) {
        return player;
      }
    }
    return null;
  }

  /// Nunca lanza: un snapshot de red puede nombrar un turno cuyo jugador aun
  /// no hemos recibido, y eso no debe tumbar la pantalla.
  PlayerState get activePlayer =>
      tryPlayerById(activePlayerId) ?? players.first;

  PlayerState get player1 => playerById(PlayerId.player1);

  PlayerState get player2 =>
      tryPlayerById(PlayerId.player2) ?? players.last;

  bool get isInputAllowed => phase == TurnPhase.idleTurn;

  /// Segundos que le quedan al jugador del turno para disparar.
  int get turnSecondsLeft {
    if (phase != TurnPhase.idleTurn) {
      return GameConfig.turnDurationSeconds;
    }
    final left = GameConfig.turnDurationTicks - (tick - turnStartedTick);
    final seconds = (left / GameConfig.ticksPerSecond).ceil();
    return seconds.clamp(0, GameConfig.turnDurationSeconds);
  }

  List<ChatLine> get visibleChat =>
      [for (final line in chatLog) if (tick < line.untilTick) line];

  void recordChat({
    required PlayerId playerId,
    required String name,
    required String text,
  }) {
    chatLog.add(
      ChatLine(
        playerId: playerId,
        name: name,
        text: text,
        untilTick: tick + GameConfig.chatLogDurationTicks,
      ),
    );
    while (chatLog.length > GameConfig.maxChatLines) {
      chatLog.removeAt(0);
    }
  }

  void pruneChat() {
    chatLog.removeWhere((line) => tick >= line.untilTick);
  }

  /// Crateres que se mandan en cada snapshot. Solo hace falta la cola: quien
  /// recibe ya tiene los anteriores aplicados en su terreno. Con este margen
  /// un cliente tendria que perderse doce explosiones seguidas para quedarse
  /// atras, y aun asi se recupera pidiendo el estado completo.
  static const int carvesPorSnapshot = 12;

  /// Snapshot completo, con todo el historial de crateres. Solo para quien
  /// llega nuevo a la partida y tiene el terreno intacto.
  Map<String, dynamic> toSnapshot() => _snapshot(desde: 0);

  /// Snapshot de cada ciclo. Mandar el historial entero de crateres hacia que
  /// el mensaje creciese durante toda la partida (200 crateres son 9 KB, cinco
  /// veces por segundo); asi el tamaño se queda fijo.
  Map<String, dynamic> toDeltaSnapshot() =>
      _snapshot(desde: carves.length - carvesPorSnapshot);

  Map<String, dynamic> _snapshot({required int desde}) {
    final base = desde < 0 ? 0 : desde;

    return {
      // Indice del primer cratere de la lista, para que el receptor sepa
      // cuales ya tiene y si se quedo demasiado atras.
      'carveBase': base,
      'carveTotal': carves.length,
      'carves': [for (final carve in carves.skip(base)) carve.toJson()],
      ..._resto(),
    };
  }

  Map<String, dynamic> _resto() => {
        'tick': tick,
        'phase': phase.name,
        'active': activePlayerId.slot,
        'winner': winner?.slot,
        'aftermath': GameConfig.netRound(aftermathAge, places: 2),
        'terrainVersion': terrainVersion,
        'turnStart': turnStartedTick,
        'order': [for (final id in turnOrder) id.slot],
        'chat': [for (final line in visibleChat) line.toJson()],
        'players': [for (final player in players) player.toJson()],
        'proj': projectile == null
            ? null
            : {
                'x': GameConfig.netRound(projectile!.x),
                'y': GameConfig.netRound(projectile!.y),
                'vx': GameConfig.netRound(projectile!.vx),
                'vy': GameConfig.netRound(projectile!.vy),
                'owner': projectile!.owner.slot,
              },
        'boom': explosion == null
            ? null
            : {
                'x': GameConfig.netRound(explosion!.x),
                'y': GameConfig.netRound(explosion!.y),
                'age': GameConfig.netRound(explosion!.age, places: 2),
                'r': GameConfig.netRound(explosion!.radius),
              },
      };
}
