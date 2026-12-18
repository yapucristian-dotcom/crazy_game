import 'dart:math' as math;

import '../../config/game_config.dart';
import '../aim/trajectory_preview.dart';
import '../events/game_event.dart';
import '../models/game_state.dart';
import '../models/player_state.dart';
import '../models/mobile_catalogo.dart';
import '../models/projectile_state.dart';
import '../models/terrain_mask.dart';
import '../models/turn_phase.dart';
import '../systems/collision_system.dart';
import '../systems/damage_system.dart';
import '../systems/physics_system.dart';
import '../systems/terrain_system.dart';
import '../systems/turn_system.dart';
import 'game_session.dart';

/// Partida en el mismo dispositivo (o anfitrión en red).
class LocalGameSession implements GameSession {
  LocalGameSession({
    math.Random? random,
    List<MatchSeat>? seats,
    this.onLocalInput,
    this.openingPlayer,
    int? semilla,
    String? mapa,
    int? segundosTurno,
    bool ssSiempre = false,
  })  : _rng = random ?? math.Random(),
        _seats = seats,
        _ssSiempre = ssSiempre {
    _startMatch(
      seats: seats,
      semilla: semilla,
      mapa: mapa,
      segundosTurno: segundosTurno,
    );
  }

  final math.Random _rng;
  final List<MatchSeat>? _seats;
  final void Function(GameEvent event)? onLocalInput;

  /// Si se pasa, ese asiento abre la partida. Si no, se sortea. Los tests
  /// fijan al jugador 1 para no depender del azar.
  final PlayerId? openingPlayer;
  final bool _ssSiempre;
  late GameState _state;
  final List<void Function()> _listeners = [];
  final PhysicsSystem _physics = PhysicsSystem();
  final CollisionSystem _collision = CollisionSystem();
  final TerrainSystem _terrain = TerrainSystem();
  final DamageSystem _damage = DamageSystem();
  final TurnSystem _turns = TurnSystem();
  int _heldMove = 0;

  /// 1 = apuntar al cielo, -1 = bajar el cañón, 0 = soltar.
  int _heldAim = 0;

  /// Último impacto de la ráfaga. La explosión espera a que no quede ningún
  /// fragmento: si se abre al caer el primero, los demás desaparecen y, si
  /// todos salen juntos del mapa, el turno se quedaba en vuelo para siempre.
  ({double x, double y, double radius, int rayos})? _estallido;

  @override
  GameState get state => _state;

  @override
  void apply(GameEvent event) {
    _aplicar(event);
    // La carga de la barra es cosmetica y va a 20 Hz; el valor definitivo
    // viaja dentro del Fire, asi que no hace falta mandarla.
    if (onLocalInput != null &&
        event is! Tick &&
        event is! StartMatch &&
        event is! SetFirePower) {
      onLocalInput!(event);
    }
  }

  /// Accion que llega por la red: se simula, pero no se vuelve a reenviar.
  @override
  void applyRemote(GameEvent event) => _aplicar(event);

  void _aplicar(GameEvent event) {
    switch (event) {
      case StartMatch(
          :final seats,
          :final terreno,
          :final mapa,
          :final semilla,
          :final segundosTurno,
        ):
        _startMatch(
          seats: seats ?? _seats,
          terreno: terreno,
          mapa: mapa,
          semilla: semilla,
          segundosTurno: segundosTurno,
        );
        _notify();
      case Move(:final playerId, :final direction):
        _onMove(playerId, direction);
      case AdjustAngle(:final playerId, :final deltaDeg):
        _onAdjustAngle(playerId, deltaDeg);
      case Fire(:final playerId, :final powerFraction, :final shot):
        _onFire(playerId, powerFraction, shot);
      case SelectShot(:final playerId, :final shot):
        _onSelectShot(playerId, shot);
      case UseItem(:final playerId, :final item, :final x, :final y):
        _onUseItem(playerId, item, x, y);
      case CycleFirePower(:final playerId):
        _onCycleFirePower(playerId);
      case SetFirePower(:final playerId, :final fraction):
        _onSetFirePower(playerId, fraction);
      case Say(:final playerId, :final text):
        _onSay(playerId, text);
      case SayAudio(:final playerId, :final url, :final durationSeconds):
        _onSayAudio(playerId, url, durationSeconds);
      case Tick():
        _onTick();
    }
  }

  @override
  void addListener(void Function() listener) {
    _listeners.add(listener);
  }

  @override
  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void _onMove(PlayerId playerId, int direction) {
    if (playerId != _state.activePlayerId || !_state.isInputAllowed) {
      return;
    }
    _heldMove = direction == 0 ? 0 : (direction < 0 ? -1 : 1);
  }

  void _onAdjustAngle(PlayerId playerId, double deltaDeg) {
    if (playerId != _state.activePlayerId || !_state.isInputAllowed) {
      return;
    }
    if (deltaDeg == 0) {
      _heldAim = 0;
      return;
    }
    _heldAim = deltaDeg > 0 ? 1 : -1;
    _nudgeAim(towardSky: _heldAim > 0, amountDeg: GameConfig.angleStepDeg);
    _notify();
  }

  void _onCycleFirePower(PlayerId playerId) {
    if (playerId != _state.activePlayerId || !_state.isInputAllowed) {
      return;
    }
    final player = _state.playerById(playerId);
    player.firePower = player.firePower.next;
    // Volver a tocar los niveles descarta la barra.
    player.firePowerFraction = null;
    _notify();
  }

  void _onSetFirePower(PlayerId playerId, double? fraction) {
    if (playerId != _state.activePlayerId || !_state.isInputAllowed) {
      return;
    }
    final player = _state.playerById(playerId);
    if (fraction == null) {
      player.firePowerFraction = null;
    } else {
      player.firePowerFraction =
          fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
    }
    _notify();
  }

  void _onSelectShot(PlayerId playerId, int shot) {
    if (playerId != _state.activePlayerId || !_state.isInputAllowed) {
      return;
    }
    final jugador = _state.playerById(playerId);
    final elegido = shot.clamp(1, 3);
    if (elegido == 3 && !_ssListo(jugador)) {
      return;
    }
    jugador.selectedShot = elegido;
    _notify();
  }

  void _onUseItem(PlayerId playerId, int item, double? x, double? y) {
    if (playerId != _state.activePlayerId || !_state.isInputAllowed) {
      return;
    }
    if (item < 0 || item > 5) {
      return;
    }
    final jugador = _state.playerById(playerId);
    if (jugador.itemUsado || jugador.items[item] <= 0) {
      return;
    }
    if (item == 1) {
      if (x == null || y == null) {
        return;
      }
      final suelo = _state.terrain.surfaceYNear(
        x.round(),
        y,
        maxClimb: GameConfig.maxClimbPx,
      );
      if (suelo >= _state.terrain.height) {
        return;
      }
      jugador.items[item] -= 1;
      jugador.itemUsado = true;
      jugador.x = x.clamp(
        GameConfig.playerRadius,
        _state.terrain.width - GameConfig.playerRadius,
      );
      jugador.y = suelo - GameConfig.playerRadius;
      _notify();
      return;
    }
    jugador.items[item] -= 1;
    jugador.itemUsado = true;
    switch (item) {
      case 0:
        jugador.doubleShot = true;
      case 2:
        jugador.hp = (jugador.hp + 250).clamp(0, GameConfig.maxHp);
      case 3:
        jugador.windBlock = true;
        _state.wind = 0;
      case 4:
        jugador.shieldTurns = 1;
      case 5:
        jugador.powerBoost = true;
    }
    _notify();
  }

  void _onFire(PlayerId playerId, double? powerFraction, int? shot) {
    if (playerId != _state.activePlayerId || !_state.isInputAllowed) {
      return;
    }
    _heldMove = 0;
    _heldAim = 0;
    _clearSpeech();

    final player = _state.activePlayer;
    if (shot != null) {
      final elegido = shot.clamp(1, 3);
      if (elegido == 3 && !_ssListo(player)) {
        return;
      }
      player.selectedShot = elegido;
    }
    if (player.selectedShot == 3 && !_ssListo(player)) {
      return;
    }
    if (powerFraction != null) {
      player.firePowerFraction =
          powerFraction.isNaN ? 0.0 : powerFraction.clamp(0.0, 1.0);
    } else {
      // Niveles: el enum manda, aunque el jugador hubiera cargado la barra
      // en un disparo anterior.
      player.firePowerFraction = null;
    }
    player.lastPower = player.firePowerFraction ?? player.firePower.asFraction;
    player.shotsFired += 1;
    final definicion = CatalogoMobiles.de(player.mobile).tiro(player.selectedShot);
    final potencia = player.launchSpeed * (player.powerBoost ? 1.25 : 1);
    final launch = TrajectoryPreview.launchFrom(
      x: player.x,
      y: player.y,
      angleRad: player.angleRad,
      power: potencia,
    );
    _state.projectile = _proyectilDe(player, definicion, launch);
    _state.rafaga.clear();
    _turns.beginProjectileFlight(_state);
    _notify();
  }

  ProjectileState _proyectilDe(
    PlayerState player,
    TiroDef definicion,
    LaunchKinematics launch,
  ) {
    final rayo = definicion.rayo;
    final dir = player.facing < 0 ? -1.0 : 1.0;
    return ProjectileState(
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
  }

  void _onTick() {
    _state.tick++;
    var hudDirty = false;

    if (_heldAim != 0 && _state.isInputAllowed) {
      _nudgeAim(
        towardSky: _heldAim > 0,
        amountDeg: GameConfig.angleSpeedDegPerSecond * GameConfig.tickDt,
      );
      hudDirty = true;
    }

    if (_heldMove != 0 && _state.isInputAllowed) {
      hudDirty = true;
    }
    _physics.applyTick(_state, moveDirection: _heldMove);
    _applyFallDeaths();

    if (_state.phase == TurnPhase.gameOver) {
      return;
    }

    if (_state.phase == TurnPhase.idleTurn) {
      final result = _damage.evaluate(_state);
      if (result.gameOver) {
        _turns.declareGameOver(_state, result.winner);
        _notify();
        return;
      }
      if (_state.tick - _state.turnStartedTick >=
          _state.turnLimitSeconds * GameConfig.ticksPerSecond) {
        _skipTurn();
        return;
      }
      if (_state.tick % GameConfig.ticksPerSecond == 0) {
        _state.pruneChat();
        hudDirty = true;
      }
    }

    if (_state.phase == TurnPhase.explosion) {
      _turns.advanceExplosion(_state, GameConfig.tickDt);
      if (_state.explosion?.isDone ?? false) {
        _turns.beginAftermath(_state);
      }
      if (hudDirty) {
        _notify();
      }
      return;
    }

    if (_state.phase == TurnPhase.aftermath) {
      _turns.advanceAftermath(_state, GameConfig.tickDt);
      if (_state.aftermathAge >= GameConfig.aftermathDuration) {
        _finishShot();
        hudDirty = true;
      }
      if (hudDirty) {
        _notify();
      }
      return;
    }

    if (_state.phase == TurnPhase.projectileFlight) {
      final dt = GameConfig.tickDt / GameConfig.projectileSubsteps;
      final viento = _state.activePlayer.windBlock ? 0.0 : _state.wind;
      for (var i = 0; i < GameConfig.projectileSubsteps; i++) {
        final vivos = List<ProjectileState>.of(_state.enVuelo);
        final siguen = <ProjectileState>[];
        for (final projectile in vivos) {
          _physics.integrateProjectile(projectile, dt, wind: viento);
          if (_intentarAbrir(projectile, siguen)) {
            continue;
          }
          if (_tryResolveImpact(projectile)) {
            continue;
          }
          siguen.add(projectile);
        }
        _state.projectile = siguen.isEmpty ? null : siguen.first;
        _state.rafaga
          ..clear()
          ..addAll(siguen.skip(1));
        if (siguen.isEmpty) {
          break;
        }
      }
      _cerrarVueloSiTermino();
      hudDirty = true;
    }

    if (hudDirty) {
      _notify();
    }
  }

  bool _intentarAbrir(ProjectileState projectile, List<ProjectileState> siguen) {
    if (projectile.splitInto < 2 || projectile.age < projectile.splitAt) {
      return false;
    }
    final dano = projectile.damage;
    final radio = projectile.radius;
    for (var i = 0; i < projectile.splitInto; i++) {
      final desvio = (i - (projectile.splitInto - 1) / 2) * 70;
      siguen.add(
        ProjectileState(
          x: projectile.x,
          y: projectile.y,
          vx: projectile.vx + desvio,
          vy: projectile.vy - 40,
          owner: projectile.owner,
          windFactor: projectile.windFactor,
          gravityScale: projectile.gravityScale,
          damage: dano,
          radius: radio,
          shot: projectile.shot,
        ),
      );
    }
    return true;
  }

  bool _tryResolveImpact(ProjectileState projectile) {
    final terreno = _state.terrain;
    if (projectile.bouncesLeft > 0 &&
        _collision.projectileHitsTerrain(projectile, terreno)) {
      projectile.vy = -projectile.vy.abs() * 0.72;
      projectile.bouncesLeft -= 1;
      projectile.y -= 2;
      return false;
    }

    if (projectile.pierceLeft > 0 &&
        _collision.projectileHitsTerrain(projectile, terreno)) {
      return false;
    }

    if (_collision.vanishesWithoutExplosion(projectile, terreno) ||
        projectile.age > GameConfig.maxProjectileSubsteps) {
      return true;
    }

    if (_collision.isBelowWorld(projectile, terreno)) {
      _detonate(
        projectile,
        projectile.x.clamp(0, terreno.width - 1.0),
        terreno.height - 1,
      );
      return true;
    }

    if (_collision.projectileHitsTerrain(projectile, terreno)) {
      _detonate(projectile, projectile.x, projectile.y);
      return true;
    }

    for (final player in _state.players) {
      if (_collision.projectileHitsPlayer(projectile, player)) {
        _detonate(projectile, projectile.x, projectile.y);
        return true;
      }
    }

    return false;
  }

  void _detonate(ProjectileState projectile, double x, double y) {
    if (projectile.rayos > 0) {
      _detonarRayos(projectile, x, y);
      return;
    }
    final radio = projectile.radius > 0
        ? projectile.radius
        : GameConfig.explosionRadius;
    final dano = projectile.damage > 0
        ? projectile.damage
        : GameConfig.maxExplosionDamage;
    _abrirYHerir(projectile, x, y, radio, dano);
    _estallido = (x: x, y: y, radius: radio, rayos: 0);
  }

  /// El cascabel solo marca. El daño y el cráter los dejan los rayos.
  void _detonarRayos(ProjectileState projectile, double x, double y) {
    final n = projectile.rayos;
    final paso = 18.0;
    final centro = (n - 1) / 2;
    double marcaX = x;
    double marcaY = y;
    for (var i = 0; i < n; i++) {
      final dx = (i - centro) * paso;
      final columna = (x + dx).clamp(0, _state.terrain.width - 1).toDouble();
      final suelo = _state.terrain.surfaceYNear(
        columna.round(),
        y,
        maxClimb: 48,
      );
      final impactoY = suelo >= _state.terrain.height ? y : suelo.toDouble();
      final esCentro = dx.abs() < 0.1;
      final dano = n == 5 && !esCentro ? 55.0 : projectile.damage;
      final radio = n == 5 && !esCentro ? 22.0 : projectile.radius;
      _abrirYHerir(projectile, columna, impactoY, radio, dano);
      if (esCentro) {
        marcaX = columna;
        marcaY = impactoY;
      }
    }
    _estallido = (x: marcaX, y: marcaY, radius: 28, rayos: n);
  }

  void _abrirYHerir(
    ProjectileState projectile,
    double x,
    double y,
    double radio,
    double dano,
  ) {
    _terrain.abrir(_state.terrain, x, y, radio);
    _state.carves.add(TerrainCarve(x: x, y: y, r: radio));
    _state.terrainVersion++;
    _damage.applyExplosion(
      _state,
      x: x,
      y: y,
      radius: radio,
      maxDamage: dano,
      attacker: projectile.owner,
      immobilize: projectile.immobilize,
    );
  }

  /// Sin balas en el aire: explota si alguna tocó, o pasa el turno si todas fallaron.
  void _cerrarVueloSiTermino() {
    if (_state.phase != TurnPhase.projectileFlight || _state.enVuelo.isNotEmpty) {
      return;
    }
    final boom = _estallido;
    _estallido = null;
    if (boom != null) {
      _turns.beginExplosion(
        _state,
        x: boom.x,
        y: boom.y,
        radius: boom.radius,
        rayos: boom.rayos,
      );
      return;
    }
    _finishShot();
  }

  void _applyFallDeaths() {
    for (final player in _state.players) {
      _damage.applyFallDeath(player, _state.terrain);
    }
  }

  void _onSay(PlayerId playerId, String text) {
    if (_state.phase == TurnPhase.gameOver || _state.tryPlayerById(playerId) == null) {
      return;
    }
    final cleaned = GameConfig.sanitizeSpeech(text);
    if (cleaned.isEmpty) {
      return;
    }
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

  void _onSayAudio(PlayerId playerId, String url, int durationSeconds) {
    if (_state.phase == TurnPhase.gameOver ||
        _state.tryPlayerById(playerId) == null) {
      return;
    }
    if (url.isEmpty || url.length > 2048) {
      return;
    }
    final seconds = durationSeconds.clamp(1, GameConfig.maxSpeechAudioSeconds);
    final ticks = math.max(
      GameConfig.speechDurationTicks,
      seconds * GameConfig.ticksPerSecond,
    );
    final player = _state.playerById(playerId);
    player.speechText = GameConfig.speechAudioMark;
    player.speechUntilTick = _state.tick + ticks;
    _state.recordChat(
      playerId: playerId,
      name: player.tag,
      text: GameConfig.speechAudioMark,
    );
    _notify();
  }

  void _clearSpeech() {
    for (final player in _state.players) {
      player.clearSpeech();
    }
  }

  void _skipTurn() {
    _heldMove = 0;
    _heldAim = 0;
    _applyFallDeaths();
    _state.phase = TurnPhase.checkWinner;
    final result = _damage.evaluate(_state);
    if (result.gameOver) {
      _turns.declareGameOver(_state, result.winner);
    } else {
      _turns.switchTurn(_state);
    }
    _notify();
  }

  void _finishShot() {
    _heldMove = 0;
    _heldAim = 0;
    _clearSpeech();
    _applyFallDeaths();
    _state.phase = TurnPhase.checkWinner;
    final result = _damage.evaluate(_state);
    if (result.gameOver) {
      _turns.declareGameOver(_state, result.winner);
    } else {
      final actor = _state.tryPlayerById(_state.activePlayerId);
      if (actor != null && actor.isAlive && actor.doubleShot) {
        actor.doubleShot = false;
        _state.phase = TurnPhase.idleTurn;
      } else {
        _turns.switchTurn(_state);
      }
    }
    _notify();
  }

  bool _ssListo(PlayerState jugador) =>
      _state.ssSiempre || jugador.ssCharge >= GameConfig.ssUmbral;

  void _nudgeAim({required bool towardSky, required double amountDeg}) {
    final player = _state.activePlayer;
    final actual = CatalogoMobiles.anguloRelativo(player);
    final siguiente = towardSky ? actual + amountDeg : actual - amountDeg;
    CatalogoMobiles.fijarAnguloRelativo(player, siguiente);
  }

  void _startMatch({
    List<MatchSeat>? seats,
    TerrainMask? terreno,
    String? mapa,
    int? semilla,
    int? segundosTurno,
  }) {
    _heldMove = 0;
    _heldAim = 0;
    _estallido = null;
    final roster = seats ??
        const [
          MatchSeat(id: PlayerId.player1, team: 0),
          MatchSeat(id: PlayerId.player2, team: 1),
        ];
    final terrain = terreno ??
        TerrainMask.valleyIsland(
          width: GameConfig.worldWidth,
          height: GameConfig.worldHeight,
        );
    final slots = _standSlots(terrain);
    final usedX = <double>[];
    final players = <PlayerState>[];

    for (final seat in roster) {
      final point = _pickTeamSlot(
        slots,
        team: seat.team,
        usedX: usedX,
        ancho: terrain.width,
      );
      usedX.add(point.x);
      final facing = seat.team == 0 ? 1 : -1;
      players.add(
        PlayerState(
          id: seat.id,
          team: seat.team,
          displayName: seat.name,
          x: point.x,
          y: point.y,
          hp: GameConfig.maxHp,
          angleRad: GameConfig.degToRad(
            seat.team == 0
                ? GameConfig.defaultAimAngleDeg
                : 180 - GameConfig.defaultAimAngleDeg,
          ),
          facing: facing,
          mobile: seat.mobile,
          coraza: seat.coraza,
        ),
      );
    }

    final order = [for (final player in players) player.id];
    if (openingPlayer != null && order.contains(openingPlayer)) {
      order
        ..remove(openingPlayer)
        ..insert(0, openingPlayer!);
    } else {
      order.shuffle(_rng);
    }

    _state = GameState(
      phase: TurnPhase.idleTurn,
      activePlayerId: order.first,
      players: players,
      terrain: terrain,
      turnOrder: order,
      mapId: mapa,
      semilla: semilla ?? 1,
      turnLimitSeconds: (segundosTurno ?? GameConfig.turnDurationSeconds)
          .clamp(8, 90),
      ssSiempre: _ssSiempre,
    );
    _turns.beginIdleTurn(_state, order.first);
  }

  /// Cambia el suelo sin barajar de nuevo el turno. Sirve al pintar un mapa
  /// cuando la partida ya nació en la isla de respaldo.
  void ponerTerreno(TerrainMask terreno) {
    _state.terrain = terreno;
    if (_state.tick != 0 || _state.carves.isNotEmpty) {
      _notify();
      return;
    }
    final slots = _standSlots(terreno);
    final usedX = <double>[];
    for (final player in _state.players) {
      final point = _pickTeamSlot(
        slots,
        team: player.team,
        usedX: usedX,
        ancho: terreno.width,
      );
      usedX.add(point.x);
      player.x = point.x;
      player.y = point.y;
    }
    _notify();
  }

  ({double x, double y}) _pickTeamSlot(
    List<({double x, double y})> slots, {
    required int team,
    required List<double> usedX,
    required int ancho,
  }) {
    final mid = ancho / 2;
    final side = slots.where((slot) {
      return team == 0 ? slot.x < mid - 24 : slot.x > mid + 24;
    }).toList();
    var pool = side.isNotEmpty ? side : slots;
    if (usedX.isNotEmpty) {
      final far = pool
          .where(
            (slot) => usedX.every(
              (x) => (slot.x - x).abs() >= GameConfig.spawnMinSeparation * 0.6,
            ),
          )
          .toList();
      if (far.isNotEmpty) {
        pool = far;
      }
    }
    return _pickSlot(pool);
  }

  List<({double x, double y})> _standSlots(TerrainMask terrain) {
    final slots = <({double x, double y})>[];
    final x0 = GameConfig.playerRadius.round();
    final x1 = terrain.width - GameConfig.playerRadius.round();
    for (var x = x0; x <= x1; x += 8) {
      for (final ledge in terrain.ledgesAt(x)) {
        if (ledge <= GameConfig.playerRadius) {
          continue;
        }
        slots.add((x: x.toDouble(), y: ledge - GameConfig.playerRadius));
      }
    }
    return slots;
  }

  ({double x, double y}) _pickSlot(
    List<({double x, double y})> slots, {
    double? avoidX,
  }) {
    var pool = slots;
    if (avoidX != null) {
      final far = slots
          .where(
            (s) => (s.x - avoidX).abs() >= GameConfig.spawnMinSeparation,
          )
          .toList();
      if (far.isNotEmpty) {
        pool = far;
      }
    }
    if (pool.isEmpty) {
      return (
        x: GameConfig.player1StartX,
        y: GameConfig.hillBaseY.toDouble() - GameConfig.playerRadius,
      );
    }
    return pool[_rng.nextInt(pool.length)];
  }

  void _notify() {
    for (final listener in List<void Function()>.of(_listeners)) {
      listener();
    }
  }
}
