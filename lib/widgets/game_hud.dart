import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/config/game_config.dart';
import '../game/core/models/game_state.dart';
import '../game/core/models/player_state.dart';
import '../game/core/models/turn_phase.dart';
import '../theme/retro_theme.dart';

/// Barra superior estilo GunBound: placa metálica con el turno, el nombre en
/// el color del equipo y un dial de ángulo. Las vidas van bajo cada gato.
class GameHud extends StatelessWidget {
  const GameHud({
    super.key,
    required this.state,
    required this.onBack,
    this.muted = false,
    this.onToggleMute,
  });

  final GameState state;
  final VoidCallback onBack;
  final bool muted;
  final VoidCallback? onToggleMute;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      decoration: RetroTheme.metalPanel(radius: 12),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BevelIconButton(
              color: RetroColors.exitFill,
              icon: Icons.logout_rounded,
              label: 'SALIR',
              semantics: 'Salir de la partida',
              onPressed: onBack,
            ),
            const SizedBox(width: 8),
            _RelojTurno(segundos: state.turnSecondsLeft, tope: state.turnLimitSeconds),
            const SizedBox(width: 8),
            Expanded(child: _TurnPlate(state: state)),
            const SizedBox(width: 8),
            _VientoCaja(viento: state.wind),
            if (onToggleMute != null) ...[
              const SizedBox(width: 8),
              Tooltip(
                message: muted ? 'Activar sonido' : 'Silenciar',
                child: _BevelIconButton(
                  color: muted ? RetroColors.powerStrong : RetroColors.muteFill,
                  icon: muted
                      ? Icons.volume_off_rounded
                      : Icons.volume_up_rounded,
                  semantics: muted ? 'Activar sonido' : 'Silenciar',
                  onPressed: onToggleMute!,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BevelIconButton extends StatelessWidget {
  const _BevelIconButton({
    required this.color,
    required this.icon,
    required this.semantics,
    required this.onPressed,
    this.label,
  });

  final Color color;
  final IconData icon;
  final String semantics;
  final String? label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantics,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: RetroTheme.bevelButton(color),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: label == null ? 28 : 20, color: Colors.white),
                if (label != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    label!,
                    style: TextStyle(
                      fontSize: 9,
                      height: 1,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      shadows: RetroTheme.outlineShadows(
                        const Color(0x88000000),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RelojTurno extends StatelessWidget {
  const _RelojTurno({required this.segundos, required this.tope});

  final int segundos;
  final int tope;

  @override
  Widget build(BuildContext context) {
    final avance = tope <= 0 ? 0.0 : (segundos / tope).clamp(0.0, 1.0);
    return SizedBox(
      width: 44,
      height: 44,
      child: CustomPaint(
        painter: _RelojPainter(avance: avance),
        child: Center(
          child: Text(
            '$segundos',
            style: const TextStyle(
              color: Color(0xFFFF8A1F),
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}

class _RelojPainter extends CustomPainter {
  _RelojPainter({required this.avance});

  final double avance;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2);
    final radio = size.width / 2 - 3;
    final arco = Rect.fromCircle(center: centro, radius: radio);
    canvas.drawCircle(centro, radio, Paint()..color = const Color(0xFF232857));
    canvas.drawArc(
      arco,
      -math.pi / 2,
      math.pi * 2 * avance,
      false,
      Paint()
        ..color = const Color(0xFFFF6A00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RelojPainter oldDelegate) => oldDelegate.avance != avance;
}

class _VientoCaja extends StatelessWidget {
  const _VientoCaja({required this.viento});

  final double viento;

  @override
  Widget build(BuildContext context) {
    final flecha = viento < -0.5
        ? Icons.arrow_back_rounded
        : viento > 0.5
            ? Icons.arrow_forward_rounded
            : Icons.horizontal_rule_rounded;
    return Container(
      width: 58,
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: RetroTheme.metalPanel(radius: 10, sunken: true),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'VIENTO',
            style: TextStyle(
              color: Color(0xFFB9C6E4),
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          Icon(flecha, color: const Color(0xFF3D8BFF), size: 16),
          Text(
            viento.abs().toStringAsFixed(0),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _TurnPlate extends StatelessWidget {
  const _TurnPlate({required this.state});

  final GameState state;

  @override
  Widget build(BuildContext context) {
    final active = state.activePlayer;
    final angle = GameConfig.radToDeg(active.angleRad).round();
    final color = RetroColors.ofTeam(active.team);
    final phaseLabel = switch (state.phase) {
      TurnPhase.gameOver => 'FIN',
      TurnPhase.projectileFlight => 'VUELO',
      TurnPhase.explosion => 'BOOM',
      TurnPhase.aftermath || TurnPhase.checkWinner => '…',
      TurnPhase.idleTurn => 'TURNO',
    };

    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: RetroTheme.metalPanel(radius: 10, sunken: true),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '—  $phaseLabel  —',
                  style: const TextStyle(
                    fontSize: 9,
                    height: 1,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w800,
                    color: RetroColors.gold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  active.displayName ?? active.id.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                    color: color,
                    shadows: RetroTheme.outlineShadows(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'ÁNGULO $angle°',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: RetroColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

