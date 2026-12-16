import 'package:flutter/material.dart';

import '../game/core/models/game_state.dart';
import '../game/core/models/player_state.dart';
import '../game/core/models/turn_phase.dart';
import '../theme/retro_theme.dart';

/// Overlay de fin de partida. No contiene reglas: solo muestra el resultado.
class GameOverBanner extends StatelessWidget {
  const GameOverBanner({
    super.key,
    required this.state,
    required this.onPlayAgain,
    this.onBackToMenu,
    this.backLabel = 'MENÚ',
  });

  final GameState state;
  final VoidCallback? onPlayAgain;
  final VoidCallback? onBackToMenu;
  final String backLabel;

  @override
  Widget build(BuildContext context) {
    if (state.phase != TurnPhase.gameOver) {
      return const SizedBox.shrink();
    }

    final winner = state.winner;
    final winnerPlayer = winner == null ? null : state.tryPlayerById(winner);
    final title = winner == null
        ? '¡EMPATE!'
        : state.players.length <= 2
        ? '¡${winner.label} GANA!'
        : '¡EQUIPO ${winnerPlayer?.team == 0 ? 'AZUL' : 'ROSA'} GANA!';
    final color = winnerPlayer == null
        ? RetroColors.gold
        : RetroColors.ofTeam(winnerPlayer.team);

    return SizedBox.expand(
      child: ColoredBox(
        color: RetroColors.scrim,
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.fromLTRB(28, 22, 28, 20),
            decoration: RetroTheme.metalPanel(
              radius: 14,
              border: RetroColors.gold,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.emoji_events_rounded,
                  size: 34,
                  color: RetroColors.gold,
                ),
                const SizedBox(height: 6),
                const Text(
                  'PARTIDA TERMINADA',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.bold,
                    color: RetroColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    color: color,
                    shadows: RetroTheme.outlineShadows(),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  winner == null
                      ? (state.players.length <= 2
                            ? 'Los dos gatos cayeron.'
                            : 'Los gatos cayeron.')
                      : state.players.length <= 2
                      ? (winnerPlayer?.team == 0
                            ? 'El gato azul se queda en pie.'
                            : 'La gata rosa se queda en pie.')
                      : (winnerPlayer?.team == 0
                            ? 'El equipo azul se queda en pie.'
                            : 'El equipo rosa se queda en pie.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: RetroColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 18),
                if (onPlayAgain != null)
                  ElevatedButton(
                    onPressed: onPlayAgain,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: RetroColors.gold,
                      foregroundColor: RetroColors.panelDark,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(
                          color: RetroColors.goldDark,
                          width: 1.5,
                        ),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                      ),
                    ),
                    child: const Text('JUGAR NUEVAMENTE'),
                  ),
                if (onBackToMenu != null) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: onBackToMenu,
                    child: Text(
                      backLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.4,
                        color: RetroColors.ink,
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
