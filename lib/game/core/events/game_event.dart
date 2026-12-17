import '../models/player_state.dart';
import '../models/terrain_mask.dart';

/// Entrada de la simulación. El HUD y, más adelante, la red, solo emiten esto.
sealed class GameEvent {
  const GameEvent();
}

class StartMatch extends GameEvent {
  const StartMatch({
    this.seats,
    this.terreno,
    this.mapa,
    this.semilla,
    this.segundosTurno,
  });

  final List<MatchSeat>? seats;
  final TerrainMask? terreno;
  final String? mapa;
  final int? semilla;
  final int? segundosTurno;
}

class Move extends GameEvent {
  const Move({required this.playerId, required this.direction});

  final PlayerId playerId;

  /// -1 izquierda, 0 soltar, 1 derecha. Se mantiene hasta el siguiente Move.
  final int direction;
}

class AdjustAngle extends GameEvent {
  const AdjustAngle({required this.playerId, required this.deltaDeg});

  final PlayerId playerId;

  /// 1 = apuntar hacia el cielo, -1 = bajar el cañón, 0 = soltar.
  final double deltaDeg;
}

class Fire extends GameEvent {
  const Fire({required this.playerId, this.powerFraction, this.shot});

  final PlayerId playerId;

  /// Fracción 0..1 de la barra de potencia con la que se soltó el disparo.
  /// Viaja dentro del propio Fire para que llegue si o si con el; null en
  /// modo niveles (manda el LEVE/MEDIO/FUERTE del jugador).
  final double? powerFraction;

  /// 1, 2 o 3 (SS). Null usa el tiro que el jugador ya eligió.
  final int? shot;
}

class SelectShot extends GameEvent {
  const SelectShot({required this.playerId, required this.shot});

  final PlayerId playerId;
  final int shot;
}

class UseItem extends GameEvent {
  const UseItem({required this.playerId, required this.item, this.x, this.y});

  final PlayerId playerId;
  final int item;
  final double? x;
  final double? y;
}

class CycleFirePower extends GameEvent {
  const CycleFirePower({required this.playerId});

  final PlayerId playerId;
}

/// Carga de la barra de potencia mientras se mantiene DISPARAR. Solo mueve
/// la potencia del jugador (y con ella el preview); no dispara. No se manda
/// por la red: el valor final va dentro del [Fire].
class SetFirePower extends GameEvent {
  const SetFirePower({required this.playerId, this.fraction});

  final PlayerId playerId;

  /// 0..1 en modo barra. Null vuelve a los tres niveles (manda [FirePower]).
  final double? fraction;
}

class Say extends GameEvent {
  const Say({required this.playerId, required this.text});

  final PlayerId playerId;
  final String text;
}

/// Aviso chico de una nota de voz. Los bytes van por HTTP; aqui solo la URL.
class SayAudio extends GameEvent {
  const SayAudio({
    required this.playerId,
    required this.url,
    required this.durationSeconds,
  });

  final PlayerId playerId;
  final String url;
  final int durationSeconds;
}

/// Un tick de reloj fijo (1/60 s). En online lo marca el anfitrión.
class Tick extends GameEvent {
  const Tick();
}

Map<String, dynamic> gameEventToNetwork(GameEvent event) {
  return switch (event) {
    Move(:final playerId, :final direction) => {
        'tipo': 'move',
        'slot': playerId.slot,
        'payload': {'direction': direction},
      },
    AdjustAngle(:final playerId, :final deltaDeg) => {
        'tipo': 'aim',
        'slot': playerId.slot,
        'payload': {'delta': deltaDeg},
      },
    Fire(:final playerId, :final powerFraction, :final shot) => {
        'tipo': 'fire',
        'slot': playerId.slot,
        'payload': <String, dynamic>{
          'fraction': ?powerFraction,
          'shot': ?shot,
        },
      },
    SelectShot(:final playerId, :final shot) => {
        'tipo': 'select_shot',
        'slot': playerId.slot,
        'payload': {'shot': shot},
      },
    UseItem(:final playerId, :final item, :final x, :final y) => {
        'tipo': 'use_item',
        'slot': playerId.slot,
        'payload': <String, dynamic>{
          'item': item,
          'x': ?x,
          'y': ?y,
        },
      },
    CycleFirePower(:final playerId) => {
        'tipo': 'power',
        'slot': playerId.slot,
        'payload': <String, dynamic>{},
      },
    SetFirePower(:final playerId, :final fraction) => {
        'tipo': 'power_set',
        'slot': playerId.slot,
        'payload': <String, dynamic>{
          'fraction': ?fraction,
        },
      },
    Say(:final playerId, :final text) => {
        'tipo': 'say',
        'slot': playerId.slot,
        'payload': {'text': text},
      },
    SayAudio(:final playerId, :final url, :final durationSeconds) => {
        'tipo': 'say_audio',
        'slot': playerId.slot,
        'payload': {'url': url, 'duracion': durationSeconds},
      },
    StartMatch() || Tick() => {
        'tipo': 'tick',
        'slot': 0,
        'payload': <String, dynamic>{},
      },
  };
}

GameEvent? gameEventFromNetwork(Map<String, dynamic> raw) {
  final slot = raw['slot'] is num
      ? (raw['slot'] as num).toInt()
      : int.tryParse('${raw['slot']}');
  final tipo = raw['tipo'];
  if (slot == null || tipo is! String) {
    return null;
  }
  final id = PlayerId.fromSlot(slot);
  final payload = raw['payload'];
  final map = payload is Map ? Map<String, dynamic>.from(payload) : <String, dynamic>{};

  return switch (tipo) {
    'move' => Move(
        playerId: id,
        direction: (map['direction'] as num?)?.toInt() ?? 0,
      ),
    'aim' => AdjustAngle(
        playerId: id,
        deltaDeg: (map['delta'] as num?)?.toDouble() ?? 0,
      ),
    'fire' => Fire(
        playerId: id,
        powerFraction: (map['fraction'] as num?)?.toDouble(),
        shot: (map['shot'] as num?)?.toInt(),
      ),
    'select_shot' => SelectShot(
        playerId: id,
        shot: (map['shot'] as num?)?.toInt() ?? 1,
      ),
    'use_item' => UseItem(
        playerId: id,
        item: (map['item'] as num?)?.toInt() ?? 0,
        x: (map['x'] as num?)?.toDouble(),
        y: (map['y'] as num?)?.toDouble(),
      ),
    'move_to' => UseItem(
        playerId: id,
        item: 1,
        x: (map['x'] as num?)?.toDouble(),
        y: (map['y'] as num?)?.toDouble(),
      ),
    'power' => CycleFirePower(playerId: id),
    'power_set' => SetFirePower(
        playerId: id,
        fraction: (map['fraction'] as num?)?.toDouble(),
      ),
    'say' => Say(playerId: id, text: '${map['text'] ?? ''}'),
    'say_audio' => SayAudio(
        playerId: id,
        url: '${map['url'] ?? ''}',
        durationSeconds: (map['duracion'] as num?)?.toInt() ?? 1,
      ),
    _ => null,
  };
}
