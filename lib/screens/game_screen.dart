import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/audio/audio_settings.dart';
import '../game/audio/bgm_controller.dart';
import '../game/audio/sfx_controller.dart';
import '../game/config/control_settings.dart';
import '../game/config/game_config.dart';
import '../game/crazy_game.dart';
import '../game/core/events/game_event.dart';
import '../game/core/models/fire_power.dart';
import '../game/core/models/player_state.dart';
import '../game/core/models/turn_phase.dart';
import '../game/core/session/game_session.dart';
import '../game/core/session/local_game_session.dart';
import '../theme/retro_theme.dart';
import '../widgets/game_controls.dart';
import '../widgets/game_hud.dart';
import '../widgets/hud_batalla.dart';
import '../widgets/game_match_overlay.dart';
import '../widgets/game_over_banner.dart';

/// Partida en vertical: escenario arriba, controles abajo.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    this.session,
    this.controlledPlayerId,
    this.startOnLoad = true,
    this.allowRestart = true,
    this.onBack,
    this.onBackLabel = 'MENÚ',
    this.canRecordVoice = false,
    this.recordingVoice = false,
    this.voiceSeconds = 0,
    this.onStartVoice,
    this.onCancelVoice,
    this.onSendVoice,
    this.onMatchEnded,
    this.mostrarCartelFin = true,
    this.seguirEnFondo = false,
  });

  final GameSession? session;
  final PlayerId? controlledPlayerId;
  final bool startOnLoad;
  final bool allowRestart;
  final VoidCallback? onBack;
  final String onBackLabel;
  final bool canRecordVoice;
  final bool recordingVoice;
  final int voiceSeconds;
  final VoidCallback? onStartVoice;
  final VoidCallback? onCancelVoice;
  final VoidCallback? onSendVoice;
  final VoidCallback? onMatchEnded;

  /// En sala el resultado es la tarjeta de la app. El cartel del juego
  /// quedaría debajo y se verían dos pantallas de fin.
  final bool mostrarCartelFin;

  /// El anfitrión sigue simulando aunque la pantalla esté apagada o el
  /// jugador haya minimizado la app.
  final bool seguirEnFondo;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameSession _session;
  late final CrazyGame _game;
  late final SfxController _sfx;
  late final BgmController _bgm;
  bool _finAvisado = false;
  int? _firmaHud;
  bool _pedirPunto = false;
  bool _arrastro = false;
  Offset? _origenToque;
  Offset? _ultimoToque;

  @override
  void initState() {
    super.initState();
    _session = widget.session ?? LocalGameSession(mapa: 'crazy');
    _session.addListener(_onSessionChanged);
    _sfx = SfxController(session: _session);
    _sfx.attach();
    _bgm = BgmController();
    _bgm.attach();
    _game = CrazyGame(
      session: _session,
      startOnLoad: widget.startOnLoad,
      seguirEnFondo: widget.seguirEnFondo,
    );
  }

  @override
  void dispose() {
    _game.detener();
    _bgm.detach();
    _sfx.detach();
    _session.removeListener(_onSessionChanged);
    super.dispose();
  }

  double _lookZoomAtStart = 1;

  PlayerId get _actor =>
      widget.controlledPlayerId ?? _session.state.activePlayerId;

  /// En red solo mandamos input cuando de verdad toca: asi el jugador ve que
  /// no es su turno y no gastamos peticiones que el anfitrion descartaria.
  bool get _puedeControlar {
    if (!_session.state.isInputAllowed) {
      return false;
    }
    final mio = widget.controlledPlayerId;
    return mio == null || mio == _session.state.activePlayerId;
  }

  void _onLookScale(ScaleUpdateDetails details, Size view) {
    if (view.width <= 0 || view.height <= 0) {
      return;
    }
    if (details.pointerCount >= 2) {
      _game.setLookZoom(_lookZoomAtStart * details.scale);
    }
    final worldPerPxX = (GameConfig.viewWidth / _game.lookZoom) / view.width;
    final worldPerPxY = (GameConfig.viewHeight / _game.lookZoom) / view.height;
    _game.panLook(
      -details.focalPointDelta.dx * worldPerPxX,
      -details.focalPointDelta.dy * worldPerPxY,
    );
  }

  void _onSessionChanged() {
    final firma = _firmaDelHud();
    if (mounted && firma != _firmaHud) {
      _firmaHud = firma;
      setState(() {});
    }
    if (!_finAvisado && _session.state.phase == TurnPhase.gameOver) {
      _finAvisado = true;
      // El mapa de 1800×900 deja de pintarse. Si sigue el bucle, la tarjeta
      // de fin y la sala de después se sienten lentas.
      _game.pauseEngine();
      widget.onMatchEnded?.call();
    }
  }

  /// El mundo Flame se entera solo. Reconstruir botones y marcador en cada
  /// foto (20 veces por segundo, y 60 mientras vuela la bala) es lo que iba
  /// frenando al invitado según avanzaba la partida.
  int _firmaDelHud() {
    final state = _session.state;
    final yo = state.tryPlayerById(_actor);
    final chat = state.visibleChat;
    var firma = Object.hash(
      state.phase,
      state.activePlayerId,
      state.turnSecondsLeft,
      state.wind,
      state.winner,
      state.winningTeam,
      chat.length,
      chat.isEmpty ? '' : chat.last.text,
      yo?.hp.round(),
      yo?.walkedThisTurn.round(),
      yo == null ? 0 : (yo.angleRad * 100).round(),
      yo?.facing,
      yo?.firePower,
      yo?.selectedShot,
      yo == null ? 0 : ((yo.firePowerFraction ?? -1) * 100).round(),
      yo?.mobile,
      Object.hashAll(yo?.items ?? const <int>[]),
    );
    for (final player in state.players) {
      firma = Object.hash(firma, player.id, player.hp.round(), player.isAlive, player.tag);
    }
    return firma;
  }

  Future<void> _volver() async {
    final salir = widget.onBack;
    if (salir == null) {
      Navigator.of(context).pop();
      return;
    }
    if (await _confirmarSalida()) {
      salir();
    }
  }

  Future<bool> _confirmarSalida() async {
    final enJuego = _session.state.phase != TurnPhase.gameOver;
    if (!enJuego) {
      return true;
    }
    final respuesta = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        backgroundColor: RetroColors.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: RetroColors.gold, width: 2),
        ),
        title: const Text(
          '¿Salir de la partida?',
          style: TextStyle(color: RetroColors.ink, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Si sales ahora, la partida se interrumpira y volvereis a la sala.',
          style: TextStyle(color: RetroColors.inkSoft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: const Text(
              'Seguir jugando',
              style: TextStyle(
                color: RetroColors.gold,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: RetroColors.exitFill,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );

    return respuesta ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final canSpeak = _session.state.phase != TurnPhase.gameOver;

    return PopScope(
      canPop: widget.onBack == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _volver();
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: const Color(0xFF7EC8F0),
        body: Stack(
          children: [
            Column(
              children: [
                SafeArea(
                  bottom: false,
                  child: ListenableBuilder(
                    listenable: AudioSettings.instance,
                    builder: (context, _) {
                      return GameHud(
                        state: _session.state,
                        muted: AudioSettings.instance.muted,
                        onToggleMute: AudioSettings.instance.toggle,
                        onBack: _volver,
                      );
                    },
                  ),
                ),
                AspectRatio(
                  aspectRatio: GameConfig.viewWidth / GameConfig.viewHeight,
                  child: ClipRect(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onScaleStart: (details) {
                            _lookZoomAtStart = _game.lookZoom;
                            _origenToque = details.localFocalPoint;
                            _ultimoToque = details.localFocalPoint;
                            _arrastro = false;
                            _game.beginUserLook();
                          },
                          onScaleUpdate: (details) {
                            _ultimoToque = details.localFocalPoint;
                            final origen = _origenToque;
                            if (origen != null &&
                                (details.localFocalPoint - origen).distance > 12) {
                              _arrastro = true;
                            }
                            _onLookScale(details, box.biggest);
                          },
                          onScaleEnd: (details) {
                            _game.endUserLook();
                            final punto = _ultimoToque;
                            if (_pedirPunto &&
                                !_arrastro &&
                                punto != null &&
                                details.pointerCount < 2) {
                              final mundo = _game.mundoEn(
                                punto,
                                box.biggest,
                              );
                              _session.apply(
                                UseItem(
                                  playerId: _actor,
                                  item: 1,
                                  x: mundo.x,
                                  y: mundo.y,
                                ),
                              );
                              setState(() => _pedirPunto = false);
                            }
                          },
                          child: Stack(
                            children: [
                              GameWidget<CrazyGame>(game: _game),
                              if (_pedirPunto)
                                const Positioned(
                                  left: 8,
                                  bottom: 8,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: Color(0xF0171A3D),
                                      borderRadius: BorderRadius.all(Radius.circular(8)),
                                    ),
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      child: Text(
                                        'Toca el mapa',
                                        style: TextStyle(
                                          color: Color(0xFFFFF3E3),
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              Positioned(
                                left: 6,
                                top: 6,
                                child: GameChatLog(state: _session.state),
                              ),
                              Positioned(
                                right: 6,
                                top: 6,
                                child: GameRoster(state: _session.state),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
                HudBatalla(
                  session: _session,
                  controlado: _actor,
                  alElegirTeletransporte: () => setState(() => _pedirPunto = true),
                ),
                const Expanded(child: _FramePanel()),
                ColoredBox(
                  color: const Color(0xFF1B2A6B),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: keyboard),
                      child: ListenableBuilder(
                        listenable: ControlSettings.instance,
                        builder: (context, _) {
                          final actorState =
                              _session.state.tryPlayerById(_actor) ??
                              _session.state.activePlayer;
                          return GameControls(
                            enabled: _puedeControlar,
                            canSpeak: canSpeak,
                            onTapSfx: _sfx.playTap,
                            canRecordVoice: widget.canRecordVoice,
                            recordingVoice: widget.recordingVoice,
                            voiceSeconds: widget.voiceSeconds,
                            onStartVoice: widget.onStartVoice,
                            onCancelVoice: widget.onCancelVoice,
                            onSendVoice: widget.onSendVoice,
                            onSpeak: (text) {
                              // Limpiamos aqui para que la red reciba lo mismo que
                              // se pinta y nunca exceda el limite del servidor.
                              final limpio = GameConfig.sanitizeSpeech(text);
                              if (limpio.isEmpty) {
                                return;
                              }
                              _session.apply(
                                Say(
                                  playerId:
                                      widget.controlledPlayerId ??
                                      _session.state.activePlayerId,
                                  text: limpio,
                                ),
                              );
                            },
                            onMoveHold: (direction) {
                              _session.apply(
                                Move(playerId: _actor, direction: direction),
                              );
                            },
                            onAimHold: (direction) {
                              _session.apply(
                                AdjustAngle(
                                  playerId: _actor,
                                  deltaDeg: direction.toDouble(),
                                ),
                              );
                            },
                            firePower: actorState.firePower,
                            powerFraction: actorState.firePowerFraction,
                            powerMode: ControlSettings.instance.powerMode,
                            onTogglePowerMode: () {
                              ControlSettings.instance.togglePowerMode();
                              final bar =
                                  ControlSettings.instance.powerMode ==
                                  PowerMode.bar;
                              _session.apply(
                                SetFirePower(
                                  playerId: _actor,
                                  fraction: bar
                                      ? (actorState.firePowerFraction ??
                                            actorState.firePower.asFraction)
                                      : null,
                                ),
                              );
                            },
                            onCyclePower: () {
                              _session.apply(
                                CycleFirePower(playerId: _actor),
                              );
                            },
                            onChargePower: (fraction) {
                              _session.apply(
                                SetFirePower(
                                  playerId: _actor,
                                  fraction: fraction,
                                ),
                              );
                            },
                            onFireCharged: (fraction) {
                              _session.apply(
                                Fire(
                                  playerId: _actor,
                                  powerFraction: fraction,
                                ),
                              );
                            },
                            onFire: () {
                              _session.apply(Fire(playerId: _actor));
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (widget.mostrarCartelFin && _session.state.phase == TurnPhase.gameOver)
              GameOverBanner(
                state: _session.state,
                onPlayAgain: widget.allowRestart
                    ? () => _session.apply(const StartMatch())
                    : null,
                onBackToMenu: _volver,
                backLabel: widget.onBackLabel,
              ),
          ],
        ),
      ),
    );
  }
}

/// Hueco entre el escenario y los controles: chapa oscura con un ligero
/// degradado y una línea dorada, como el marco de los paneles de GunBound.
class _FramePanel extends StatelessWidget {
  const _FramePanel();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF1B2A6B),
      child: SizedBox.expand(),
    );
  }
}
