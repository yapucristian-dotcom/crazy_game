import 'package:flutter/material.dart';

import '../game/config/game_config.dart';
import '../game/core/events/game_event.dart';
import '../game/core/models/game_state.dart';
import '../game/core/models/mobile_catalogo.dart';
import '../game/core/models/player_state.dart';
import '../game/core/session/game_session.dart';

/// Viento, vida por equipo, tiros, ítems y movimiento.
/// Caminar, disparar, chat y micrófono siguen en los controles de siempre.
class HudBatalla extends StatelessWidget {
  const HudBatalla({
    super.key,
    required this.session,
    required this.controlado,
    this.alElegirTeletransporte,
  });

  final GameSession session;
  final PlayerId controlado;

  /// El teletransporte espera un toque en el mapa. No se gasta hasta entonces.
  final VoidCallback? alElegirTeletransporte;

  @override
  Widget build(BuildContext context) {
    final state = session.state;
    final yo = state.tryPlayerById(controlado) ?? state.activePlayer;
    final mobile = CatalogoMobiles.de(yo.mobile);
    final angulo = CatalogoMobiles.anguloRelativo(yo).round();
    final viento = state.wind;
    final flecha = viento < -0.5 ? '←' : viento > 0.5 ? '→' : '·';
    final ultimo = yo.lastPower == null ? '—' : '${(yo.lastPower! * 100).round()}';
    final presupuesto = GameConfig.walkBudgetPerTurn;
    final queda = presupuesto <= 0
        ? 0
        : ((1 - yo.walkedThisTurn / presupuesto) * 100).round().clamp(0, 100);
    final miTurno = state.isInputAllowed && yo.id == state.activePlayerId;
    final ssListo = state.ssSiempre || yo.ssCharge >= GameConfig.ssUmbral;

    final carga = yo.firePowerFraction ?? yo.lastPower ?? 0;
    final turno = state.activePlayer;

    return Material(
      color: const Color(0xF0171A3D),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    miTurno ? 'TU TURNO  ${turno.tag}' : 'TURNO  ${turno.tag}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFFFF3E3),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  'último: $ultimo',
                  style: const TextStyle(color: Color(0xFFFFC43D), fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _BarraFuerza(carga: carga.toDouble(), ultimo: yo.lastPower),
            Row(
              children: [
                Text(
                  'VIENTO $flecha ${viento.abs().toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: Color(0xFFFFC43D),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(
                  '${state.turnSecondsLeft}s',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 8),
                Text(
                  'ÁNGULO $angulo°',
                  style: const TextStyle(color: Color(0xFFFFF3E3)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              mobile.nombre,
              style: const TextStyle(color: Color(0xFFFFB067), fontSize: 12),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                for (var i = 1; i <= 3; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: ChoiceChip(
                      label: Text(
                        i == 3
                            ? (state.ssSiempre
                                ? 'SS'
                                : 'SS ${yo.ssCharge.round()}/${GameConfig.ssUmbral.round()}')
                            : '$i',
                      ),
                      selected: yo.selectedShot == i,
                      onSelected: miTurno && (i != 3 || ssListo)
                          ? (_) => session.apply(SelectShot(playerId: yo.id, shot: i))
                          : null,
                    ),
                  ),
                const Spacer(),
                Text(
                  'MOV $queda%',
                  style: const TextStyle(
                    color: Color(0xFF3BD16F),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < CatalogoMobiles.items.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: ActionChip(
                        label: Text('${CatalogoMobiles.items[i]} ${yo.items[i]}'),
                        onPressed: miTurno && yo.items[i] > 0 && !yo.itemUsado
                            ? () {
                                if (i == 1) {
                                  alElegirTeletransporte?.call();
                                  return;
                                }
                                session.apply(UseItem(playerId: yo.id, item: i));
                              }
                            : null,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                _EquipoHp(titulo: 'NARANJA', color: const Color(0xFFFF6A00), team: 0, state: state),
                const SizedBox(width: 8),
                _EquipoHp(titulo: 'AZUL', color: const Color(0xFF3D8BFF), team: 1, state: state),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BarraFuerza extends StatelessWidget {
  const _BarraFuerza({required this.carga, required this.ultimo});

  final double carga;
  final double? ultimo;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 10,
      child: LayoutBuilder(
        builder: (context, box) {
          final marca = ultimo == null ? null : (ultimo!.clamp(0, 1) * box.maxWidth);
          return Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: carga.clamp(0, 1).toDouble(),
                  minHeight: 10,
                  backgroundColor: const Color(0xFF232857),
                  color: const Color(0xFFFF6A00),
                ),
              ),
              if (marca != null)
                Positioned(
                  left: marca.clamp(0, box.maxWidth - 2),
                  top: 0,
                  bottom: 0,
                  child: const ColoredBox(
                    color: Color(0xFFFFF3E3),
                    child: SizedBox(width: 2),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _EquipoHp extends StatelessWidget {
  const _EquipoHp({
    required this.titulo,
    required this.color,
    required this.team,
    required this.state,
  });

  final String titulo;
  final Color color;
  final int team;
  final GameState state;

  @override
  Widget build(BuildContext context) {
    final jugadores = [
      for (final jugador in state.players)
        if (jugador.team == team) jugador,
    ];
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
          ),
          for (final jugador in jugadores)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      jugador.tag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: jugador.isAlive ? Colors.white : Colors.white38,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  Text(
                    '${jugador.hp.round()}',
                    style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          for (final jugador in jugadores)
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: (jugador.hp / GameConfig.maxHp).clamp(0, 1).toDouble(),
                minHeight: 4,
                backgroundColor: const Color(0xFF232857),
                color: color,
              ),
            ),
        ],
      ),
    );
  }
}
