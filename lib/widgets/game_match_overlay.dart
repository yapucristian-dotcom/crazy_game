import 'package:flutter/material.dart';

import '../game/config/game_config.dart';
import '../game/core/models/game_state.dart';
import '../theme/retro_theme.dart';

/// Historial corto de chat, esquina izquierda del escenario.
class GameChatLog extends StatelessWidget {
  const GameChatLog({super.key, required this.state});

  final GameState state;

  @override
  Widget build(BuildContext context) {
    final lines = state.visibleChat;
    if (lines.isEmpty) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 176),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: RetroColors.rosterFill,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: RetroColors.rosterLine, width: 1.2),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(7, 5, 7, 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${line.name}: ',
                            style: TextStyle(
                              fontSize: 9,
                              height: 1.15,
                              fontWeight: FontWeight.bold,
                              color: RetroColors.ofPlayer(line.playerId),
                            ),
                          ),
                          TextSpan(
                            text: line.text,
                            style: const TextStyle(
                              fontSize: 9,
                              height: 1.15,
                              color: Color(0xFFF5F5F5),
                            ),
                          ),
                        ],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lista de jugadores con su vida y la cuenta atrás, esquina derecha.
class GameRoster extends StatelessWidget {
  const GameRoster({super.key, required this.state});

  final GameState state;

  @override
  Widget build(BuildContext context) {
    final ids = state.turnOrder.isNotEmpty
        ? state.turnOrder
        : [for (final player in state.players) player.id];
    final shown = [
      for (final id in ids)
        if (state.tryPlayerById(id) != null) state.playerById(id),
    ];
    if (shown.isEmpty) {
      return const SizedBox.shrink();
    }
    final urgent = state.turnSecondsLeft <= 5;

    return IgnorePointer(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 140),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: RetroColors.rosterFill,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: RetroColors.rosterLine, width: 1.2),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state.isInputAllowed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 11,
                          color: urgent ? RetroColors.hpLow : RetroColors.gold,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${state.turnSecondsLeft}s',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.4,
                            color: urgent ? RetroColors.hpLow : RetroColors.gold,
                            shadows: RetroTheme.outlineShadows(),
                          ),
                        ),
                      ],
                    ),
                  ),
                for (final player in shown)
                  _RosterRow(
                    name: player.tag,
                    hp: player.hp,
                    alive: player.isAlive,
                    active: player.id == state.activePlayerId,
                    color: RetroColors.ofTeam(player.team),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RosterRow extends StatelessWidget {
  const _RosterRow({
    required this.name,
    required this.hp,
    required this.alive,
    required this.active,
    required this.color,
  });

  final String name;
  final double hp;
  final bool alive;
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = (hp / GameConfig.maxHp).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          if (active)
            const Icon(Icons.play_arrow_rounded, size: 10, color: RetroColors.gold)
          else
            const SizedBox(width: 10),
          const SizedBox(width: 2),
          SizedBox(
            width: 34,
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9,
                height: 1.1,
                fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                color: alive ? color : const Color(0x88AAAAAA),
                decoration: alive ? null : TextDecoration.lineThrough,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: RetroColors.hpBack,
                borderRadius: BorderRadius.circular(2),
                border: Border.all(color: const Color(0xFF000000), width: 0.8),
              ),
              child: alive
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: ratio,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: RetroColors.hpColor(ratio),
                            borderRadius: BorderRadius.circular(1.5),
                          ),
                        ),
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 18,
            child: Text(
              alive ? '${hp.round()}' : 'KO',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 8,
                height: 1,
                fontWeight: FontWeight.bold,
                color: alive ? const Color(0xFFF5F5F5) : const Color(0x88AAAAAA),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
