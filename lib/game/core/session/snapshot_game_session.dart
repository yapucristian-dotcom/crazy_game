import 'dart:math' as math;

import '../../config/game_config.dart';
import '../aim/trajectory_preview.dart';
import '../events/game_event.dart';
import '../models/explosion_state.dart';
import '../models/game_state.dart';
import '../models/mobile_catalogo.dart';
import '../models/player_state.dart';
import '../models/projectile_state.dart';
import '../models/terrain_mask.dart';
import '../models/turn_phase.dart';
import '../systems/collision_system.dart';
import '../systems/physics_system.dart';
import '../systems/terrain_system.dart';
import 'game_session.dart';

/// Vista remota: pinta snapshots del anfitrión y reenvía el input local.
class SnapshotGameSession implements GameSession {
  SnapshotGameSession({
    required List<MatchSeat> seats,
    required this.localPlayerId,
    this.onLocalInput,
    this.ssSiempre = false,
    this.semillaEsperada,
  }) : _seats = seats {
    _state = _lobbyState(seats);
    if (semillaEsperada != null) {
      _state.semilla = semillaEsperada!;
    }
  }

  final List<MatchSeat> _seats;
  final PlayerId localPlayerId;
  final bool ssSiempre;

  /// Semilla de esta partida. La sala la cambia al empezar otra: un snapshot
  /// con otra semilla es la ronda anterior y no se puede pintar encima.
  final int? semillaEsperada;
  final void Function(GameEvent event)? onLocalInput;
  final TerrainSystem _terrain = TerrainSystem();
  final PhysicsSystem _physics = PhysicsSystem();
  final CollisionSystem _collision = CollisionSystem();
  late GameState _state;
  final List<void Function()> _listeners = [];
  int _heldMove = 0;
  int _heldAim = 0;

  /// Pasos que ya di en este turno. Un snapshot que todavía no los trae no
  /// puede devolverme al borde: llega con retraso y, si el anfitrión aún no
  /// caminó, me teletransporta de vuelta.
  double _pasosLocales = 0;
  int _tickAlSoltarPaso = -1;
  int _tickAlSoltarAim = -1;
  double? _anguloLocal;
  bool _huecoEnCrateres = false;
  bool _prediciendoDisparo = false;
  bool _conservarBalaLocal = false;
  bool _balaDetenida = false;
  bool _potenciaPredicha = false;
  int _ultimoTick = -1;
  int _tickAlDisparar = -1;

  /// Tick de una ronda ya cerrada. Sus fotos llegan tarde y, si se pintan
  /// encima de la siguiente, el invitado reconstruye el mapa una y otra vez.
  int? _tickRondaVieja;

  /// Cierto cuando nos perdimos crateres y el terreno que pintamos ya no es el
  /// del anfitrion. Quien nos use debe pedir el estado completo.
  bool get necesitaEstadoCompleto => _huecoEnCrateres;

  /// La vista volvió a la isla de respaldo porque empezó otra partida.
  /// Hay que volver a estampar el mapa, aunque el id no haya cambiado.
  bool get sueloPendiente => _sueloPendiente;
  bool _sueloPendiente = false;

  void consumirSueloPendiente() => _sueloPendiente = false;

  /// Sustituye la isla de respaldo por el suelo del mapa y vuelve a abrir
  /// los cráteres que ya llegaron del anfitrión.
  void instalarTerreno(TerrainMask terreno) {
    final previos = List<TerrainCarve>.of(_state.carves);
    _state.terrain = terreno;
    _state.carves.clear();
    _state.terrainVersion++;
    for (final carve in previos) {
      _terrain.abrir(_state.terrain, carve.x, carve.y, carve.r);
      _state.carves.add(carve);
      _state.terrainVersion++;
    }
    _notify();
  }

  @override
  GameState get state => _state;

  @override
  void apply(GameEvent event) {
    switch (event) {
      case Tick():
        _predictTick();
      case StartMatch():
        break;
      case Move(:final playerId, :final direction):
        if (playerId != localPlayerId) {
          break;
        }
        final antes = _heldMove;
        _heldMove = direction == 0 ? 0 : (direction < 0 ? -1 : 1);
        if (_heldMove == 0 && antes != 0) {
          _tickAlSoltarPaso = _state.tick;
          final yo = _state.tryPlayerById(localPlayerId);
          _pasosLocales = yo?.walkedThisTurn ?? 0;
        }
        onLocalInput?.call(event);
      case AdjustAngle(:final playerId, :final deltaDeg):
        if (playerId != localPlayerId) {
          break;
        }
        final antes = _heldAim;
        _heldAim = deltaDeg == 0 ? 0 : (deltaDeg > 0 ? 1 : -1);
        if (_heldAim != 0 && _esMiTurno) {
          _nudgeAim(towardSky: _heldAim > 0, amountDeg: GameConfig.angleStepDeg);
          _anguloLocal = _state.playerById(localPlayerId).angleRad;
          _notify();
        }
        if (_heldAim == 0 && antes != 0) {
          _tickAlSoltarAim = _state.tick;
          _anguloLocal = _state.tryPlayerById(localPlayerId)?.angleRad;
        }
        onLocalInput?.call(event);
      case Say(:final playerId, :final text):
        if (_state.tryPlayerById(playerId) != null &&
            _state.phase != TurnPhase.gameOver) {
          final cleaned = GameConfig.sanitizeSpeech(text);
          if (cleaned.isNotEmpty) {
            final player = _state.playerById(playerId);
            player.speechText = cleaned;
            player.speechUntilTick = _state.tick + GameConfig.speechDurationTicks;
            _state.recordChat(
              playerId: playerId,
              name: player.tag,
              text: cleaned,
            );
            _notify();
          }
        }
        if (playerId == localPlayerId) {
          onLocalInput?.call(event);
        }
      case SayAudio(:final playerId, :final url, :final durationSeconds):
        if (_state.tryPlayerById(playerId) != null &&
            _state.phase != TurnPhase.gameOver &&
            url.isNotEmpty &&
            url.length <= 2048) {
          final seconds =
              durationSeconds.clamp(1, GameConfig.maxSpeechAudioSeconds);
          final ticks = seconds * GameConfig.ticksPerSecond;
          final until = ticks > GameConfig.speechDurationTicks
              ? ticks
              : GameConfig.speechDurationTicks;
          final player = _state.playerById(playerId);
          player.speechText = GameConfig.speechAudioMark;
          player.speechUntilTick = _state.tick + until;
          _state.recordChat(
            playerId: playerId,
            name: player.tag,
            text: GameConfig.speechAudioMark,
          );
          _notify();
        }
      case CycleFirePower(:final playerId):
        if (playerId == localPlayerId) {
          if (_esMiTurno) {
            final player = _state.playerById(playerId);
            player.firePower = player.firePower.next;
            player.firePowerFraction = null;
            _potenciaPredicha = true;
            _notify();
          }
          onLocalInput?.call(event);
        }
      case SetFirePower(:final playerId, :final fraction):
        // Solo mueve el preview local; el valor final viaja en el Fire.
        if (playerId == localPlayerId && _esMiTurno) {
          final player = _state.playerById(playerId);
          if (fraction == null) {
            player.firePowerFraction = null;
          } else {
            player.firePowerFraction =
                fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
          }
          _potenciaPredicha = true;
          _notify();
        }
      case Fire(:final playerId, :final powerFraction):
        if (playerId == localPlayerId) {
          if (_esMiTurno) {
            final player = _state.playerById(playerId);
            if (powerFraction != null) {
              player.firePowerFraction =
                  powerFraction.isNaN ? 0.0 : powerFraction.clamp(0.0, 1.0);
            } else {
              player.firePowerFraction = null;
            }
            _potenciaPredicha = true;
          }
          _dispararLocal();
          onLocalInput?.call(event);
        }
      case SelectShot(:final playerId, :final shot):
        if (playerId == localPlayerId && _esMiTurno) {
          final elegido = shot.clamp(1, 3);
          final jugador = _state.playerById(playerId);
          if (elegido == 3 &&
              !_state.ssSiempre &&
              jugador.ssCharge < GameConfig.ssUmbral) {
            break;
          }
          jugador.selectedShot = elegido;
          _notify();
          onLocalInput?.call(event);
        }
      case UseItem(:final playerId):
        if (playerId == localPlayerId && _esMiTurno) {
          onLocalInput?.call(event);
        }
    }
  }

  @override
  void applyRemote(GameEvent event) => apply(event);

  @override
  void addListener(void Function() listener) {
    _listeners.add(listener);
  }

  @override
  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void ingestSnapshot(Map<String, dynamic> json) {
    final semilla = _readInt(json['seed']);
    if (semillaEsperada != null &&
        semilla != null &&
        semilla != semillaEsperada) {
      return;
    }
    final tick = _readInt(json['tick']);
    final carveTotal = _readInt(json['carveTotal']);
    if (_esFotoDeRondaAnterior(tick)) {
      return;
    }
    // Una ronda nueva arranca el reloj cerca de cero y sin cráteres, y solo
    // después del final. Un HTTP del arranque que llega tarde, a mitad de
    // partida, tiene el mismo aspecto: si lo tomáramos por ronda nueva, el
    // mapa de 1800×900 se volvería a montar en cada sondeo y el teléfono
    // se quedaría lento incluso al salir de la sala.
    if (_pareceRondaNueva(tick, carveTotal)) {
      _tickRondaVieja = _ultimoTick;
      _reiniciarVista();
    }
    // Un estado sin fase es el borrador del servidor (semilla y asientos),
    // no la simulación. Aplicarlo borraba la bala y el final de la partida.
    final phaseName = json['phase'];
    if (phaseName is! String) {
      return;
    }
    final esFin = phaseName == TurnPhase.gameOver.name;
    // Ya vimos el final. Un vuelo que salió antes y llega ahora no puede
    // reabrir el turno.
    if (_state.phase == TurnPhase.gameOver && !esFin) {
      return;
    }
    final tickViejo = tick != null && tick < _ultimoTick;
    // Quien acaba de entrar pide el historial completo, pero el socket ya va
    // por delante y el HTTP llega con un reloj menor. Si lo tiramos entero,
    // el hueco no se cierra y el cliente se queda bajando el mapa a 80 ms:
    // la caminata se ve lenta y el final tarda en pintarse. Solo un estado
    // con el historial desde el primer cráter puede cerrar ese hueco.
    if (_huecoEnCrateres && tickViejo && !esFin) {
      final base = _readInt(json['carveBase']) ?? 0;
      final crudo = json['carves'];
      final total = crudo is List ? base + crudo.length : 0;
      if (base == 0 && total > _state.carves.length) {
        _aplicarCrateres(json);
        _notify();
      }
      return;
    }
    // Un GET que salio antes del disparo no puede borrar el proyectil que
    // ya estamos pintando. DragonBound hace lo mismo: se ignora el estado
    // mas viejo que lo que el cliente ya vio. El fin sí se acepta: si no,
    // un paquete de vuelo más nuevo deja al invitado sin ver el resultado.
    if (tickViejo && !esFin) {
      return;
    }
    if (_prediciendoDisparo && !_anfitrionYaDisparo(json)) {
      // Solo se ignora lo que salio antes de disparar. Si el anfitrion sigue
      // avanzando el reloj en nuestro turno sin bala, es que no le llego el
      // Fire y hay que alinearse para reenviar.
      if (tick == null || tick <= _tickAlDisparar) {
        return;
      }
      _prediciendoDisparo = false;
      _balaDetenida = false;
    }
    // El fin puede llegar con un reloj menor que el último vuelo. No
    // retrocedemos la marca: un paquete de vuelo rezagado no debe reabrir
    // la partida encima del resultado.
    if (tick != null && tick >= _ultimoTick) {
      _ultimoTick = tick;
    }
    final balaLocal = _state.projectile;
    final rafagaLocal = List<ProjectileState>.of(_state.rafaga);
    _conservarBalaLocal = false;
    if (_prediciendoDisparo && _anfitrionYaDisparo(json)) {
      if (_anfitrionCerroElDisparo(json)) {
        _prediciendoDisparo = false;
        _balaDetenida = false;
      } else {
        _conservarBalaLocal = _deboConservarBala(json, balaLocal);
      }
    }
    _applySnapshot(json);
    if (_conservarBalaLocal && balaLocal != null) {
      _state.projectile = balaLocal;
      _state.rafaga
        ..clear()
        ..addAll(rafagaLocal);
      _state.phase = TurnPhase.projectileFlight;
    }
    _notify();
  }

  /// Solo el final de la ronda anterior puede anunciar la siguiente. A mitad
  /// de partida un reloj bajo es un paquete atrasado, no un mapa nuevo.
  bool _pareceRondaNueva(int? tick, int? carveTotal) {
    return tick != null &&
        carveTotal != null &&
        _state.phase == TurnPhase.gameOver &&
        tick <= GameConfig.ticksPerSecond * 2 &&
        tick < _ultimoTick &&
        carveTotal < _state.carves.length;
  }

  /// Una foto con el reloj de la ronda cerrada no puede pisar la que acaba
  /// de empezar. Cuando la nueva ya se acercó a ese reloj, el tope se olvida.
  bool _esFotoDeRondaAnterior(int? tick) {
    final viejo = _tickRondaVieja;
    if (viejo == null || tick == null) {
      return false;
    }
    if (_ultimoTick > viejo - GameConfig.ticksPerSecond * 5) {
      _tickRondaVieja = null;
      return false;
    }
    return tick >= viejo;
  }

  bool get _esMiTurno =>
      _state.isInputAllowed && _state.activePlayerId == localPlayerId;

  /// El paso propio ya va a 60 Hz: pintarlo otra vez entre fotos lo atrasaría.
  bool pintaAlInstante(PlayerId id) =>
      id == localPlayerId && _esMiTurno && _heldMove != 0;

  /// La bala propia se integra aquí hasta que el anfitrión confirma el tiro.
  bool get previendoDisparoPropio => _prediciendoDisparo;

  /// Mientras camino, apunto o acabo de soltar, mando yo mi pose hasta
  /// que el anfitrión la refleje. Si pasa medio segundo y sigue sin
  /// coincidir, su estado manda: el paso o el ángulo no eran válidos.
  bool _deboConservarPose(Map<String, dynamic> mapa) {
    if (!_esMiTurno) {
      return false;
    }
    if (_heldMove != 0 || _heldAim != 0) {
      return true;
    }
    if (_deboConservarAngulo(mapa)) {
      return true;
    }
    if (_pasosLocales <= 0.5) {
      return false;
    }
    final walked = (mapa['walked'] as num?)?.toDouble();
    if (walked != null && walked + 0.5 >= _pasosLocales) {
      _pasosLocales = 0;
      return false;
    }
    return _state.tick - _tickAlSoltarPaso < 24;
  }

  /// Tras soltar el ángulo, el primer snapshot atrasado todavía trae la mira
  /// anterior. Se conserva el ángulo local hasta que el host lo confirme.
  bool _deboConservarAngulo(Map<String, dynamic> mapa) {
    final local = _anguloLocal;
    if (local == null || _tickAlSoltarAim < 0) {
      return false;
    }
    final remoto = (mapa['angle'] as num?)?.toDouble();
    if (remoto != null &&
        (remoto - local).abs() <= GameConfig.degToRad(0.5)) {
      _anguloLocal = null;
      _tickAlSoltarAim = -1;
      return false;
    }
    if (_state.tick - _tickAlSoltarAim < 24) {
      return true;
    }
    _anguloLocal = null;
    _tickAlSoltarAim = -1;
    return false;
  }

  /// El anfitrion ya simuló este disparo: trae el proyectil, la explosion o
  /// el turno siguiente. Cualquier snapshot anterior se descarta.
  bool _anfitrionYaDisparo(Map<String, dynamic> json) {
    if (json['proj'] is Map || json['boom'] is Map) {
      return true;
    }
    final shots = json['shots'];
    if (shots is List && shots.isNotEmpty) {
      return true;
    }
    final phaseName = json['phase'];
    if (phaseName is! String) {
      return false;
    }
    return phaseName == TurnPhase.projectileFlight.name ||
        phaseName == TurnPhase.explosion.name ||
        phaseName == TurnPhase.aftermath.name ||
        phaseName == TurnPhase.gameOver.name ||
        (phaseName == TurnPhase.idleTurn.name &&
            _readInt(json['active']) != localPlayerId.slot);
  }

  bool _anfitrionCerroElDisparo(Map<String, dynamic> json) {
    if (json['boom'] is Map) {
      return true;
    }
    final phaseName = json['phase'];
    if (phaseName is! String) {
      return false;
    }
    return phaseName == TurnPhase.explosion.name ||
        phaseName == TurnPhase.aftermath.name ||
        phaseName == TurnPhase.gameOver.name ||
        (phaseName == TurnPhase.idleTurn.name &&
            _readInt(json['active']) != localPlayerId.slot);
  }

  /// La bala del host confirma el tiro. Si viene atrasada, sigue mandando
  /// la predicción local; solo un salto grande hacia adelante pega al host.
  bool _deboConservarBala(Map<String, dynamic> json, ProjectileState? local) {
    if (local == null) {
      return false;
    }
    final host = _proyectilDelSnapshot(json);
    if (host == null) {
      return true;
    }
    final dx = host.x - local.x;
    final dy = host.y - local.y;
    final dist = math.sqrt(dx * dx + dy * dy);
    final atras = dx * local.vx + dy * local.vy < 0;
    if (atras || dist <= 80) {
      return true;
    }
    return false;
  }

  ProjectileState? _proyectilDelSnapshot(Map<String, dynamic> json) {
    final shots = json['shots'];
    if (shots is List && shots.isNotEmpty && shots.first is Map) {
      return ProjectileState.fromJson(Map<String, dynamic>.from(shots.first as Map));
    }
    final proj = json['proj'];
    if (proj is Map) {
      return ProjectileState.fromJson(Map<String, dynamic>.from(proj));
    }
    return null;
  }

  void _dispararLocal() {
    if (!_esMiTurno || _state.projectile != null) {
      return;
    }
    _heldMove = 0;
    _heldAim = 0;
    final player = _state.activePlayer;
    final definicion = CatalogoMobiles.de(player.mobile).tiro(player.selectedShot);
    final potencia = player.launchSpeed * (player.powerBoost ? 1.25 : 1);
    final launch = TrajectoryPreview.launchFrom(
      x: player.x,
      y: player.y,
      angleRad: player.angleRad,
      power: potencia,
    );
    final rayo = definicion.rayo;
    final dir = player.facing < 0 ? -1.0 : 1.0;
    _state.projectile = ProjectileState(
      x: launch.x,
      y: launch.y,
      vx: rayo ? dir * player.launchSpeed : launch.vx,
      vy: rayo ? 0 : launch.vy,
      owner: player.id,
      windFactor: player.windBlock ? 0 : definicion.factorViento,
      gravityScale: definicion.gravedad,
      bouncesLeft: definicion.rebotes,
      pierceLeft: definicion.perfora,
      beam: rayo,
      immobilize: definicion.inmoviliza,
      damage: definicion.dano,
      radius: definicion.radio,
      splitAt: definicion.seAbreEnTick,
      splitInto: definicion.proyectiles > 1 ? definicion.proyectiles : 0,
      shot: player.selectedShot,
      rayos: definicion.rayos,
    );
    _state.rafaga.clear();
    _state.phase = TurnPhase.projectileFlight;
    _prediciendoDisparo = true;
    _conservarBalaLocal = false;
    _balaDetenida = false;
    _tickAlDisparar = _state.tick;
    _notify();
  }

  void _avanzarProyectil() {
    final projectile = _state.projectile;
    if (projectile == null) {
      return;
    }
    final dt = GameConfig.tickDt / GameConfig.projectileSubsteps;
    for (var i = 0; i < GameConfig.projectileSubsteps; i++) {
      _physics.integrateProjectile(projectile, dt, wind: _state.wind);
      if (_collision.vanishesWithoutExplosion(projectile, _state.terrain) ||
          _collision.isBelowWorld(projectile, _state.terrain) ||
          _collision.projectileHitsTerrain(projectile, _state.terrain) ||
          _state.players.any(
            (player) => _collision.projectileHitsPlayer(projectile, player),
          )) {
        // El hoyo y el daño los pinta el anfitrion; aqui solo dejamos de
        // integrar para que la bala no atraviese el mapa.
        _balaDetenida = true;
        return;
      }
    }
  }

  void _predictTick() {
    if (_prediciendoDisparo && _state.projectile != null) {
      // Tras el impacto la bala se queda quieta hasta la foto del anfitrion.
      // Seguir avisando a 60 Hz en ese hueco congelaba los botones del final.
      if (_balaDetenida) {
        return;
      }
      _avanzarProyectil();
      _notify();
      return;
    }
    if (!_esMiTurno) {
      return;
    }
    var dirty = false;
    if (_heldAim != 0) {
      _nudgeAim(
        towardSky: _heldAim > 0,
        amountDeg: GameConfig.angleSpeedDegPerSecond * GameConfig.tickDt,
      );
      _anguloLocal = _state.playerById(localPlayerId).angleRad;
      dirty = true;
    }
    if (_heldMove != 0) {
      dirty = true;
    }
    _physics.applyTick(_state, moveDirection: _heldMove);
    if (_esMiTurno && _heldMove != 0) {
      _pasosLocales = _state.playerById(localPlayerId).walkedThisTurn;
    }
    if (dirty) {
      _notify();
    }
  }

  void _nudgeAim({required bool towardSky, required double amountDeg}) {
    final player = _state.activePlayer;
    final actual = CatalogoMobiles.anguloRelativo(player);
    CatalogoMobiles.fijarAnguloRelativo(
      player,
      towardSky ? actual + amountDeg : actual - amountDeg,
    );
  }

  void _applySnapshot(Map<String, dynamic> json) {
    final phaseName = json['phase'];
    if (phaseName is String) {
      _state.phase = TurnPhase.values.firstWhere(
        (item) => item.name == phaseName,
        orElse: () => _state.phase,
      );
    }
    final active = _readInt(json['active']);
    if (active != null) {
      _state.activePlayerId = PlayerId.fromSlot(active);
    }
    final winner = _readInt(json['winner']);
    _state.winner = winner != null ? PlayerId.fromSlot(winner) : null;
    _state.tick = _readInt(json['tick']) ?? _state.tick;
    _state.aftermathAge = _readDouble(json['aftermath']) ?? 0;
    _state.turnStartedTick = _readInt(json['turnStart']) ?? _state.turnStartedTick;

    final rawOrder = json['order'];
    if (rawOrder is List) {
      _state.turnOrder
        ..clear()
        ..addAll([
          for (final item in rawOrder)
            if (_readInt(item) != null) PlayerId.fromSlot(_readInt(item)!),
        ]);
    }

    final rawChat = json['chat'];
    if (rawChat is List) {
      _state.chatLog
        ..clear()
        ..addAll([
          for (final item in rawChat)
            if (item is Map) ChatLine.fromJson(Map<String, dynamic>.from(item)),
        ]);
    }

    final rawPlayers = json['players'];
    if (rawPlayers is List) {
      for (final item in rawPlayers) {
        if (item is! Map) {
          continue;
        }
        final mapa = Map<String, dynamic>.from(item);
        final slot = _readInt(mapa['id']);
        if (slot == null) {
          continue;
        }
        final id = PlayerId.fromSlot(slot);
        final existing = _state.tryPlayerById(id);
        if (existing != null) {
          existing.applyJson(
            mapa,
            conservarPose: id == localPlayerId && _deboConservarPose(mapa),
            conservarPotencia: id == localPlayerId && _potenciaPredicha,
          );
        } else {
          final created = PlayerState(
            id: id,
            x: 0,
            y: 0,
            hp: GameConfig.maxHp,
            angleRad: GameConfig.degToRad(GameConfig.defaultAimAngleDeg),
            facing: 1,
          );
          created.applyJson(mapa);
          _state.players.add(created);
        }
      }
    }

    if (json['wind'] is num) {
      _state.wind = (json['wind'] as num).toDouble();
    }
    if (json['mapId'] is String) {
      _state.mapId = json['mapId'] as String;
    }
    if (json['seed'] is num) {
      _state.semilla = (json['seed'] as num).toInt();
    }
    if (json['winningTeam'] is num) {
      _state.winningTeam = (json['winningTeam'] as num).toInt();
    }
    if (json['turnLimit'] is num) {
      _state.turnLimitSeconds = (json['turnLimit'] as num).toInt();
    }
    if (json.containsKey('ssAlways')) {
      _state.ssSiempre = json['ssAlways'] == true;
    }
    if (json.containsKey('delayTurns')) {
      _state.turnosPorDemora = json['delayTurns'] == true;
    }
    if (json['turnIndex'] is num) {
      _state.turnIndex = (json['turnIndex'] as num).toInt();
    }

    final shots = json['shots'];
    if (shots is List && shots.isNotEmpty) {
      final lista = <ProjectileState>[];
      for (final item in shots) {
        if (item is Map) {
          lista.add(ProjectileState.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      _state.projectile = lista.isEmpty ? null : lista.first;
      _state.rafaga
        ..clear()
        ..addAll(lista.skip(1));
    } else {
      final proj = json['proj'];
      if (proj is Map) {
        _state.projectile = ProjectileState.fromJson(
          Map<String, dynamic>.from(proj),
        );
        _state.rafaga.clear();
      } else {
        _state.projectile = null;
        _state.rafaga.clear();
      }
    }

    final boom = json['boom'];
    if (boom is Map) {
      final mapa = Map<String, dynamic>.from(boom);
      _state.explosion = ExplosionState(
        x: _readDouble(mapa['x']) ?? 0,
        y: _readDouble(mapa['y']) ?? 0,
        radius: _readDouble(mapa['r']) ?? GameConfig.explosionRadius,
        rayos: _readInt(mapa['rays']) ?? 0,
      )..age = _readDouble(mapa['age']) ?? 0;
    } else {
      _state.explosion = null;
    }

    _aplicarCrateres(json);
  }

  void _reiniciarVista() {
    _state = _lobbyState(_seats);
    _sueloPendiente = true;
    _ultimoTick = -1;
    _huecoEnCrateres = false;
    _prediciendoDisparo = false;
    _conservarBalaLocal = false;
    _balaDetenida = false;
    _potenciaPredicha = false;
    _tickAlDisparar = -1;
    _heldMove = 0;
    _heldAim = 0;
    _pasosLocales = 0;
    _tickAlSoltarPaso = -1;
    _tickAlSoltarAim = -1;
    _anguloLocal = null;
  }

  /// El anfitrion solo manda la cola de crateres, con el indice del primero.
  /// Aplicamos los que aun no tenemos; si la cola empieza mas adelante de
  /// donde vamos es que perdimos alguno por el camino y hay que pedir el
  /// historial completo.
  void _aplicarCrateres(Map<String, dynamic> json) {
    final rawCarves = json['carves'];
    if (rawCarves is! List) {
      return;
    }
    final base = _readInt(json['carveBase']) ?? 0;
    if (base > _state.carves.length) {
      _huecoEnCrateres = true;
      return;
    }
    _huecoEnCrateres = false;

    for (var i = _state.carves.length - base; i < rawCarves.length; i++) {
      final item = rawCarves[i];
      if (item is! Map) {
        continue;
      }
      final carve = TerrainCarve.fromJson(Map<String, dynamic>.from(item));
      _terrain.abrir(_state.terrain, carve.x, carve.y, carve.r);
      _state.carves.add(carve);
      _state.terrainVersion++;
    }
  }

  GameState _lobbyState(List<MatchSeat> seats) {
    final terrain = TerrainMask.valleyIsland(
      width: GameConfig.worldWidth,
      height: GameConfig.worldHeight,
    );
    return GameState(
      phase: TurnPhase.idleTurn,
      activePlayerId: seats.first.id,
      players: [
        for (final seat in seats)
          PlayerState(
            id: seat.id,
            team: seat.team,
            displayName: seat.name,
            x: seat.team == 0 ? GameConfig.player1StartX : GameConfig.player2StartX,
            y: GameConfig.hillBaseY.toDouble() - GameConfig.playerRadius,
            hp: GameConfig.maxHp,
            angleRad: GameConfig.degToRad(
              seat.team == 0
                  ? GameConfig.defaultAimAngleDeg
                  : 180 - GameConfig.defaultAimAngleDeg,
            ),
            facing: seat.team == 0 ? 1 : -1,
            mobile: seat.mobile,
            coraza: seat.coraza,
          ),
      ],
      terrain: terrain,
      ssSiempre: ssSiempre,
    );
  }

  void _notify() {
    for (final listener in List<void Function()>.of(_listeners)) {
      listener();
    }
  }

  static int? _readInt(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse('$value');
  }

  static double? _readDouble(dynamic value) {
    if (value is double) {
      return value;
    }
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse('$value');
  }
}
