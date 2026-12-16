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
            Expanded(child: _TurnPlate(state: state)),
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
          _AngleDial(angleDeg: angle, color: color),
          const SizedBox(width: 6),
          Text(
            'ÁNGULO $angle°',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: RetroColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Medio dial con aguja, como el indicador de ángulo del móvil en GunBound.
class _AngleDial extends StatelessWidget {
  const _AngleDial({required this.angleDeg, required this.color});

  final int angleDeg;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(40, 24),
      painter: _AngleDialPainter(angleDeg: angleDeg, color: color),
    );
  }
}

class _AngleDialPainter extends CustomPainter {
  _AngleDialPainter({required this.angleDeg, required this.color});

  final int angleDeg;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 2);
    final radius = size.width / 2 - 2;
    final arc = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      arc,
      math.pi,
      math.pi,
      true,
      Paint()..color = RetroColors.slot,
    );
    canvas.drawArc(
      arc,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = RetroColors.slotLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final tick = Paint()
      ..color = RetroColors.inkSoft
      ..strokeWidth = 1;
    for (var deg = 0; deg <= 180; deg += 30) {
      final rad = math.pi + deg * math.pi / 180;
      final outer = center + Offset(math.cos(rad), math.sin(rad)) * radius;
      final inner =
          center + Offset(math.cos(rad), math.sin(rad)) * (radius - 3);
      canvas.drawLine(inner, outer, tick);
    }

    final rad = math.pi + angleDeg.clamp(0, 180) * math.pi / 180;
    final tip = center + Offset(math.cos(rad), math.sin(rad)) * (radius - 2);
    canvas.drawLine(
      center,
      tip,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(center, 2.4, Paint()..color = RetroColors.gold);
  }

  @override
  bool shouldRepaint(covariant _AngleDialPainter oldDelegate) {
    return oldDelegate.angleDeg != angleDeg || oldDelegate.color != color;
  }
}
