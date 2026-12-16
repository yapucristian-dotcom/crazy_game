import 'dart:async';

import 'package:flutter/material.dart';

import '../game/config/game_config.dart';
import '../game/core/models/fire_power.dart';
import '../theme/retro_theme.dart';

/// Controles táctiles en la zona de pulgar (abajo, vertical).
///
/// Panel metálico estilo GunBound: botones con bisel, medidor de potencia
/// y un gran botón de disparo. La potencia se elige de dos formas, a gusto
/// del jugador ([powerMode]):
///
/// - NIVELES: un toque en el medidor recorre LEVE / MEDIO / FUERTE y
///   DISPARAR dispara al instante.
/// - BARRA: se mantiene DISPARAR y la barra se va llenando; al soltar sale
///   el tiro con esa fuerza (al llegar al tope sale solo), como en GunBound.
class GameControls extends StatefulWidget {
  const GameControls({
    super.key,
    required this.enabled,
    required this.onMoveHold,
    required this.onAimHold,
    required this.onFire,
    this.firePower = FirePower.medium,
    this.onCyclePower,
    this.powerMode = PowerMode.levels,
    this.onTogglePowerMode,
    this.powerFraction,
    this.onChargePower,
    this.onFireCharged,
    this.canSpeak = false,
    this.onSpeak,
    this.onTapSfx,
    this.canRecordVoice = false,
    this.recordingVoice = false,
    this.voiceSeconds = 0,
    this.onStartVoice,
    this.onCancelVoice,
    this.onSendVoice,
  });

  final bool enabled;
  final void Function(int direction) onMoveHold;

  /// 1 = subir cañón, -1 = bajar, 0 = soltar.
  final void Function(int direction) onAimHold;
  /// Disparo en modo niveles (o en modo barra si no hay [onFireCharged]).
  final VoidCallback onFire;
  final FirePower firePower;
  final VoidCallback? onCyclePower;
  final PowerMode powerMode;
  final VoidCallback? onTogglePowerMode;

  /// Última fracción de barra fijada para el jugador (para pintarla cuando
  /// no se está cargando). Null si aún no usó la barra.
  final double? powerFraction;

  /// Se llama unas 20 veces por segundo mientras se carga la barra, con la
  /// fracción actual, para que el preview de la parábola la refleje.
  final ValueChanged<double>? onChargePower;

  /// Disparo en modo barra, con la fracción 0..1 con la que se soltó.
  final ValueChanged<double>? onFireCharged;
  final bool canSpeak;
  final ValueChanged<String>? onSpeak;
  final VoidCallback? onTapSfx;
  final bool canRecordVoice;
  final bool recordingVoice;
  final int voiceSeconds;
  final VoidCallback? onStartVoice;
  final VoidCallback? onCancelVoice;
  final VoidCallback? onSendVoice;

  @override
  State<GameControls> createState() => _GameControlsState();
}

class _GameControlsState extends State<GameControls> {
  /// Paso del reloj de carga. 16 ms ≈ un frame; el aviso a [onChargePower]
  /// se espacia a uno de cada tres (≈ 20 Hz).
  static const _chargeStep = Duration(milliseconds: 16);

  bool _left = false;
  bool _right = false;
  bool _aimUp = false;
  bool _aimDown = false;
  final TextEditingController _speech = TextEditingController();

  /// Fracción de barra mientras se mantiene DISPARAR; null si no se carga.
  double? _charge;
  Timer? _chargeTimer;
  int _chargeTicks = 0;

  @override
  void dispose() {
    _chargeTimer?.cancel();
    _speech.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(GameControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled) {
      _left = false;
      _right = false;
      _aimUp = false;
      _aimDown = false;
      widget.onMoveHold(0);
      widget.onAimHold(0);
      // Se acabo el turno con el dedo puesto: la carga se pierde, no dispara.
      _cancelCharge();
    }
    if (oldWidget.powerMode != widget.powerMode) {
      _cancelCharge();
    }
    if (oldWidget.canSpeak && !widget.canSpeak) {
      _speech.clear();
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  bool get _barMode => widget.powerMode == PowerMode.bar;

  void _fireDown() {
    if (!widget.enabled) {
      return;
    }
    if (!_barMode) {
      widget.onFire();
      return;
    }
    if (_charge != null) {
      return;
    }
    _chargeTicks = 0;
    setState(() => _charge = 0);
    widget.onChargePower?.call(0);
    _chargeTimer?.cancel();
    _chargeTimer = Timer.periodic(_chargeStep, (_) => _chargeTick());
  }

  void _chargeTick() {
    if (!mounted) {
      return;
    }
    _chargeTicks++;
    final elapsed = _chargeTicks * _chargeStep.inMicroseconds / 1e6;
    final fraction = (elapsed / GameConfig.powerChargeSeconds).clamp(0.0, 1.0);
    setState(() => _charge = fraction);
    if (fraction >= 1) {
      // Tope: sale solo, como en GunBound.
      _fireCharged();
      return;
    }
    if (_chargeTicks % 3 == 0) {
      widget.onChargePower?.call(fraction);
    }
  }

  void _fireUp() {
    if (_charge != null) {
      _fireCharged();
    }
  }

  void _fireCharged() {
    final fraction = _charge;
    _chargeTimer?.cancel();
    _chargeTimer = null;
    if (fraction == null) {
      return;
    }
    if (mounted) {
      setState(() => _charge = null);
    } else {
      _charge = null;
    }
    final charged = widget.onFireCharged;
    if (charged != null) {
      charged(fraction);
    } else {
      widget.onFire();
    }
  }

  void _cancelCharge() {
    _chargeTimer?.cancel();
    _chargeTimer = null;
    if (_charge != null) {
      _charge = null;
      if (mounted) {
        setState(() {});
      }
    }
  }

  void _setLeft(bool down) {
    if (!widget.enabled) {
      return;
    }
    _left = down;
    if (down) {
      widget.onTapSfx?.call();
    }
    widget.onMoveHold((_left ? -1 : 0) + (_right ? 1 : 0));
  }

  void _setRight(bool down) {
    if (!widget.enabled) {
      return;
    }
    _right = down;
    if (down) {
      widget.onTapSfx?.call();
    }
    widget.onMoveHold((_left ? -1 : 0) + (_right ? 1 : 0));
  }

  void _setAimUp(bool down) {
    if (!widget.enabled) {
      return;
    }
    _aimUp = down;
    if (down) {
      _aimDown = false;
      widget.onTapSfx?.call();
    }
    widget.onAimHold(_aimUp ? 1 : (_aimDown ? -1 : 0));
  }

  void _setAimDown(bool down) {
    if (!widget.enabled) {
      return;
    }
    _aimDown = down;
    if (down) {
      _aimUp = false;
      widget.onTapSfx?.call();
    }
    widget.onAimHold(_aimDown ? -1 : (_aimUp ? 1 : 0));
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            RetroColors.panelLight,
            RetroColors.panel,
            RetroColors.panelDark,
          ],
        ),
        border: Border(top: BorderSide(color: RetroColors.gold, width: 2)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.canSpeak && widget.onSpeak != null) ...[
              widget.recordingVoice
                  ? _VoiceRow(
                      seconds: widget.voiceSeconds,
                      maxSeconds: GameConfig.maxSpeechAudioSeconds,
                      onCancel: () {
                        widget.onTapSfx?.call();
                        widget.onCancelVoice?.call();
                      },
                      onSend: () {
                        widget.onTapSfx?.call();
                        widget.onSendVoice?.call();
                      },
                    )
                  : _SpeechRow(
                      controller: _speech,
                      enabled: widget.canSpeak,
                      canRecord:
                          widget.canRecordVoice && widget.onStartVoice != null,
                      onStartVoice: () {
                        widget.onTapSfx?.call();
                        widget.onStartVoice?.call();
                      },
                      onSend: () {
                        widget.onTapSfx?.call();
                        widget.onSpeak!(_speech.text);
                        _speech.clear();
                        FocusManager.instance.primaryFocus?.unfocus();
                      },
                    ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: _HoldButton(
                    enabled: widget.enabled,
                    label: '←',
                    onDown: () => _setLeft(true),
                    onUp: () => _setLeft(false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _HoldButton(
                    enabled: widget.enabled,
                    label: '→',
                    onDown: () => _setRight(true),
                    onUp: () => _setRight(false),
                  ),
                ),
                const SizedBox(width: 14),
                const _PanelLabel('ÁNGULO'),
                const SizedBox(width: 8),
                Expanded(
                  child: _HoldButton(
                    enabled: widget.enabled,
                    label: '▲',
                    fontSize: 20,
                    color: RetroColors.muteFill,
                    onDown: () => _setAimUp(true),
                    onUp: () => _setAimUp(false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _HoldButton(
                    enabled: widget.enabled,
                    label: '▼',
                    fontSize: 20,
                    color: RetroColors.muteFill,
                    onDown: () => _setAimDown(true),
                    onUp: () => _setAimDown(false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _PowerModeRow(
              mode: widget.powerMode,
              onToggle: widget.onTogglePowerMode == null
                  ? null
                  : () {
                      widget.onTapSfx?.call();
                      widget.onTogglePowerMode!();
                    },
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  flex: 5,
                  child: _HoldButton(
                    enabled: widget.enabled,
                    label: _charge != null ? 'SUELTA' : 'DISPARAR',
                    fontSize: 18,
                    height: 58,
                    color: RetroColors.fire,
                    textColor: RetroColors.goldLight,
                    letterSpacing: 2,
                    onDown: _fireDown,
                    onUp: _fireUp,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 4,
                  child: _PowerButton(
                    enabled: widget.enabled,
                    mode: widget.powerMode,
                    power: widget.firePower,
                    fraction: _charge ?? widget.powerFraction,
                    charging: _charge != null,
                    onPressed: _barMode || widget.onCyclePower == null
                        ? null
                        : () {
                            widget.onTapSfx?.call();
                            widget.onCyclePower!();
                          },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Selector NIVELES / BARRA. Es una preferencia del jugador, así que vive
/// en una fila propia, pequeña, y no en el medidor.
class _PowerModeRow extends StatelessWidget {
  const _PowerModeRow({required this.mode, required this.onToggle});

  final PowerMode mode;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const _PanelLabel('MODO'),
        const SizedBox(width: 8),
        for (final option in PowerMode.values) ...[
          _ModeChip(
            label: option.label,
            selected: option == mode,
            onTap: onToggle == null || option == mode ? null : onToggle,
          ),
          const SizedBox(width: 4),
        ],
        const Spacer(),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              mode == PowerMode.bar
                  ? 'MANTÉN DISPARAR Y SUELTA'
                  : 'TOCA EL MEDIDOR PARA CAMBIAR',
              style: const TextStyle(
                fontSize: 9,
                letterSpacing: 0.6,
                fontWeight: FontWeight.w700,
                color: RetroColors.inkSoft,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: onTap == null ? null : (_) => onTap!(),
      child: Container(
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: selected
            ? RetroTheme.bevelButton(RetroColors.gold, radius: 6, pressed: true)
            : RetroTheme.metalPanel(radius: 6, sunken: true),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 9,
            height: 1,
            letterSpacing: 1,
            fontWeight: FontWeight.w900,
            color: selected ? RetroColors.panelDark : RetroColors.inkSoft,
          ),
        ),
      ),
    );
  }
}

class _PanelLabel extends StatelessWidget {
  const _PanelLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        letterSpacing: 1.4,
        fontWeight: FontWeight.w900,
        color: RetroColors.gold,
      ),
    );
  }
}

class _SpeechRow extends StatelessWidget {
  const _SpeechRow({
    required this.controller,
    required this.enabled,
    required this.onSend,
    this.canRecord = false,
    this.onStartVoice,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSend;
  final bool canRecord;
  final VoidCallback? onStartVoice;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 44,
            child: TextField(
              controller: controller,
              enabled: enabled,
              maxLength: GameConfig.maxSpeechChars,
              maxLines: 1,
              textInputAction: TextInputAction.send,
              onSubmitted: enabled ? (_) => onSend() : null,
              cursorColor: RetroColors.gold,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: RetroColors.ink,
              ),
              decoration: InputDecoration(
                hintText: 'Escribe…',
                hintStyle: const TextStyle(color: RetroColors.inkSoft),
                counterText: '',
                filled: true,
                fillColor: RetroColors.slot,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: RetroColors.slotLine,
                    width: 1.6,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: RetroColors.slotLine,
                    width: 1.6,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: RetroColors.gold,
                    width: 1.8,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (canRecord) ...[
          SizedBox(
            height: 44,
            width: 52,
            child: _HoldButton(
              enabled: enabled,
              label: 'MIC',
              fontSize: 13,
              height: 44,
              compact: true,
              color: RetroColors.muteFill,
              onDown: onStartVoice ?? () {},
              onUp: () {},
            ),
          ),
          const SizedBox(width: 8),
        ],
        SizedBox(
          height: 44,
          child: _HoldButton(
            enabled: enabled,
            label: 'ENVIAR',
            fontSize: 14,
            height: 44,
            compact: true,
            color: RetroColors.gold,
            textColor: RetroColors.panelDark,
            onDown: onSend,
            onUp: () {},
          ),
        ),
      ],
    );
  }
}

class _VoiceRow extends StatelessWidget {
  const _VoiceRow({
    required this.seconds,
    required this.maxSeconds,
    required this.onCancel,
    required this.onSend,
  });

  final int seconds;
  final int maxSeconds;
  final VoidCallback onCancel;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final progress = maxSeconds <= 0
        ? 0.0
        : (seconds / maxSeconds).clamp(0.0, 1.0);
    return Row(
      children: [
        SizedBox(
          height: 44,
          width: 52,
          child: _HoldButton(
            enabled: true,
            label: 'X',
            fontSize: 16,
            height: 44,
            compact: true,
            color: RetroColors.exitFill,
            onDown: onCancel,
            onUp: () {},
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 44,
            child: DecoratedBox(
              decoration: RetroTheme.metalPanel(radius: 10, sunken: true),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: progress,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: RetroColors.exitFill.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.mic,
                          size: 14,
                          color: RetroColors.exitFill,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${_reloj(seconds)} / ${_reloj(maxSeconds)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: RetroColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          height: 44,
          child: _HoldButton(
            enabled: true,
            label: 'ENVIAR',
            fontSize: 14,
            height: 44,
            compact: true,
            color: RetroColors.gold,
            textColor: RetroColors.panelDark,
            onDown: onSend,
            onUp: () {},
          ),
        ),
      ],
    );
  }

  static String _reloj(int total) {
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

/// Medidor de potencia, como la barra de GunBound. En modo niveles se
/// enciende un tercio, dos tercios o toda y un toque cambia el nivel; en
/// modo barra se llena de forma continua mientras se mantiene DISPARAR y
/// muestra el porcentaje.
class _PowerButton extends StatelessWidget {
  const _PowerButton({
    required this.enabled,
    required this.power,
    this.mode = PowerMode.levels,
    this.fraction,
    this.charging = false,
    this.onPressed,
  });

  final bool enabled;
  final FirePower power;
  final PowerMode mode;

  /// Fracción a pintar en modo barra (la carga en curso o la última usada).
  final double? fraction;
  final bool charging;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final canTap = enabled && onPressed != null;
    final bar = mode == PowerMode.bar;
    final pct = (fraction ?? (bar ? power.asFraction : 0)).clamp(0.0, 1.0);
    final band = bar ? FirePower.bandFor(pct) : power;
    final fill = switch (band) {
      FirePower.light => RetroColors.powerLight,
      FirePower.medium => RetroColors.powerMedium,
      FirePower.strong => RetroColors.powerStrong,
    };
    final width = bar
        ? pct
        : switch (power) {
            FirePower.light => 0.34,
            FirePower.medium => 0.67,
            FirePower.strong => 1.0,
          };
    final value = bar ? '${(pct * 100).round()}%' : power.label;
    // Mientras se carga la barra sigue al dedo: sin animacion, que iria
    // un frame por detras y se veria a saltos.
    final animation = charging ? Duration.zero : const Duration(milliseconds: 160);

    return Listener(
      onPointerDown: canTap
          ? (_) {
              onPressed!();
            }
          : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 120),
        opacity: enabled ? 1 : 0.45,
        child: Container(
          height: 58,
          padding: const EdgeInsets.fromLTRB(8, 5, 8, 6),
          decoration: RetroTheme.metalPanel(radius: 10, sunken: true),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: _PanelLabel('POTENCIA'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1,
                      letterSpacing: 0.8,
                      color: fill,
                      fontWeight: FontWeight.w900,
                      shadows: RetroTheme.outlineShadows(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              SizedBox(
                height: 16,
                child: Stack(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: RetroColors.hpBack,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: RetroColors.bevelDark,
                          width: 1,
                        ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(2),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: width,
                          heightFactor: 1,
                          child: AnimatedContainer(
                            duration: animation,
                            decoration: BoxDecoration(
                              color: fill,
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: const Align(
                              alignment: Alignment.topCenter,
                              child: FractionallySizedBox(
                                heightFactor: 0.45,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Color(0x55FFFFFF),
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(3),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const _GaugeTicks(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Separadores de los tres tramos del medidor.
class _GaugeTicks extends StatelessWidget {
  const _GaugeTicks();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          const Spacer(),
          if (i < 2)
            const SizedBox(
              width: 1.5,
              child: ColoredBox(color: RetroColors.bevelDark),
            ),
        ],
      ],
    );
  }
}

class _HoldButton extends StatefulWidget {
  const _HoldButton({
    required this.enabled,
    required this.label,
    required this.onDown,
    required this.onUp,
    this.height = 56,
    this.fontSize = 26,
    this.color = RetroColors.panelLight,
    this.textColor = RetroColors.ink,
    this.letterSpacing = 0,
    this.compact = false,
  });

  final bool enabled;
  final String label;
  final VoidCallback onDown;
  final VoidCallback onUp;
  final double height;
  final double fontSize;
  final Color color;
  final Color textColor;
  final double letterSpacing;

  /// Botones chicos (ENVIAR, MIC): sin sombra borrosa ni contorno de texto.
  final bool compact;

  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> {
  bool _pressed = false;

  void _down() {
    setState(() => _pressed = true);
    widget.onDown();
  }

  void _up() {
    if (_pressed) {
      setState(() => _pressed = false);
    }
    widget.onUp();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: widget.enabled ? (_) => _down() : null,
      onPointerUp: widget.enabled ? (_) => _up() : null,
      onPointerCancel: widget.enabled ? (_) => _up() : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 120),
        opacity: widget.enabled ? 1 : 0.45,
        child: Container(
          height: widget.height,
          padding: widget.compact
              ? const EdgeInsets.symmetric(horizontal: 12)
              : EdgeInsets.zero,
          alignment: Alignment.center,
          decoration: RetroTheme.bevelButton(
            widget.color,
            pressed: _pressed,
            crisp: widget.compact,
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: widget.fontSize,
              height: widget.compact ? 1.15 : 1,
              letterSpacing: widget.letterSpacing,
              color: widget.textColor,
              fontWeight: widget.compact ? FontWeight.w800 : FontWeight.w900,
              shadows: widget.compact
                  ? null
                  : RetroTheme.outlineShadows(const Color(0x99000000)),
            ),
          ),
        ),
      ),
    );
  }
}
