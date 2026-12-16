import 'dart:math' as math;

import '../../config/game_config.dart';
import '../aim/trajectory_preview.dart';
import '../events/game_event.dart';
import '../models/game_state.dart';
import '../models/player_state.dart';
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
  })  : _rng = random ?? math.Random(),
        _seats = seats {
    _startMatch(seats: seats);
  }

  final math.Random _rng;
  final List<MatchSeat>? _seats;
  final void Function(GameEvent event)? onLocalInput;

  /// Si se pasa, ese asiento abre la partida. Si no, se sortea. Los tests
  /// fijan al jugador 1 para no depender del azar.
  final PlayerId? openingPlayer;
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
      case StartMatch(:final seats):
        _startMatch(seats: seats ?? _seats);
        _notify();
      case Move(:final playerId, :final direction):
        _onMove(playerId, direction);
      case AdjustAngle(:final playerId, :final deltaDeg):
        _onAdjustAngle(playerId, deltaDeg);
      case Fire(:final playerId, :final powerFraction):
        _onFire(playerId, powerFraction);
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

  void _onFire(PlayerId playerId, double? powerFraction) {
    if (playerId != _state.activePlayerId || !_state.isInputAllowed) {
      return;
    }
    _heldMove = 0;
    _heldAim = 0;
    _clearSpeech();

    final player = _state.activePlayer;
    if (powerFraction != null) {
      player.firePowerFraction =
          powerFraction.isNaN ? 0.0 : powerFraction.clamp(0.0, 1.0);
    } else {
      // Niveles: el enum manda, aunque el jugador hubiera cargado la barra
      // en un disparo anterior.
      player.firePowerFraction = null;
    }
    final launch = TrajectoryPreview.launchFrom(
      x: player.x,
      y: player.y,
      angleRad: player.angleRad,
      power: player.launchSpeed,
    );
    _state.projectile = ProjectileState(
      x: launch.x,
      y: launch.y,
      vx: launch.vx,
      vy: launch.vy,
      owner: player.id,
    );
    _turns.beginProjectileFlight(_state);
    _notify();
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
      if (_state.tick - _state.turnStartedTick >= GameConfig.turnDurationTicks) {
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

    final projectile = _state.projectile;
    if (projectile != null) {
      final dt = GameConfig.tickDt / GameConfig.projectileSubsteps;
      for (var i = 0; i < GameConfig.projectileSubsteps; i++) {
        _physics.integrateProjectile(projectile, dt);
        if (_tryResolveImpact(projectile)) {
          hudDirty = true;
          break;
        }
      }
    }

    if (hudDirty) {
      _notify();
    }
  }

  bool _tryResolveImpact(ProjectileState projectile) {
    if (_collision.vanishesWithoutExplosion(projectile)) {
      _finishShot();
      return true;
    }

    if (_collision.isBelowWorld(projectile)) {
      _detonate(
        projectile.x.clamp(0, GameConfig.worldWidth - 1.0),
        GameConfig.worldHeight - 1,
      );
      return true;
    }

    if (_collision.projectileHitsTerrain(projectile, _state.terrain)) {
      _detonate(projectile.x, projectile.y);
      return true;
    }

    for (final player in _state.players) {
      if (_collision.projectileHitsPlayer(projectile, player)) {
        _detonate(projectile.x, projectile.y);
        return true;
      }
    }

    return false;
  }

  void _detonate(double x, double y) {
    _terrain.carveCircle(
      _state.terrain,
      x,
      y,
      GameConfig.explosionRadius,
    );
    _state.carves.add(
      TerrainCarve(x: x, y: y, r: GameConfig.explosionRadius),
    );
    _state.terrainVersion++;
    _damage.applyExplosion(
      _state,
      x: x,
      y: y,
      radius: GameConfig.explosionRadius,
    );
    _turns.beginExplosion(_state, x: x, y: y);
  }

  void _applyFallDeaths() {
    for (final player in _state.players) {
      _damage.applyFallDeath(player);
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
      _turns.switchTurn(_state);
    }
    _notify();
  }

  void _nudgeAim({required bool towardSky, required double amountDeg}) {
    final player = _state.activePlayer;
    var deg = GameConfig.radToDeg(player.angleRad);
    if (towardSky) {
      if ((deg - 90).abs() < 0.05) {
        return;
      }
      deg += deg < 90 ? amountDeg : -amountDeg;
    } else {
      deg += deg <= 90 ? -amountDeg : amountDeg;
    }
    player.angleRad = GameConfig.degToRad(
      deg.clamp(GameConfig.minAngleDeg, GameConfig.maxAngleDeg),
    );
  }

  void _startMatch({List<MatchSeat>? seats}) {
    _heldMove = 0;
    _heldAim = 0;
    final roster = seats ??
        const [
          MatchSeat(id: PlayerId.player1, team: 0),
          MatchSeat(id: PlayerId.player2, team: 1),
        ];
    final terrain = TerrainMask.valleyIsland(
      width: GameConfig.worldWidth,
      height: GameConfig.worldHeight,
    );
    final slots = _standSlots(terrain);
    final usedX = <double>[];
    final players = <PlayerState>[];

    for (final seat in roster) {
      final point = _pickTeamSlot(slots, team: seat.team, usedX: usedX);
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
    );
    _turns.beginIdleTurn(_state, order.first);
  }

  ({double x, double y}) _pickTeamSlot(
    List<({double x, double y})> slots, {
    required int team,
    required List<double> usedX,
  }) {
    final mid = GameConfig.worldWidth / 2;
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
