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
    final angulo = CatalogoMobiles.anguloUniversal(yo).round();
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

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xFF1B2A6B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'TURNO  ${turno.tag}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                Text(
                  'Último: $ultimo',
                  style: const TextStyle(color: Color(0xFFD5E2FF), fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _BarraFuerza(carga: carga.toDouble(), ultimo: yo.lastPower),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.air_rounded, size: 14, color: const Color(0xFFFFC56A)),
                const SizedBox(width: 4),
                Text(
                  'VIENTO $flecha ${viento.abs().toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: Color(0xFFFFC56A),
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.hourglass_bottom_rounded, size: 13, color: Colors.white70),
                const SizedBox(width: 3),
                Text(
                  '${state.turnSecondsLeft}s',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                ),
                const SizedBox(width: 8),
                Text(
                  'ÁNGULO $angulo°',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    mobile.nombre,
                    style: const TextStyle(color: Color(0xFFFFB067), fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F8F4E),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    child: Text(
                      'MOV $queda%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 1; i <= 3; i++) ...[
                  if (i > 1) const SizedBox(width: 8),
                  Expanded(
                    child: _BotonTiro(
                      etiqueta: i == 3 ? 'SS' : '$i',
                      elegido: yo.selectedShot == i,
                      activo: miTurno && (i != 3 || ssListo),
                      onPressed: () => session.apply(SelectShot(playerId: yo.id, shot: i)),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < CatalogoMobiles.items.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _BotonItem(
                        icono: _iconoItem(i),
                        texto: '${CatalogoMobiles.items[i]} ${yo.items[i]}',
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
            const SizedBox(height: 8),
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

IconData _iconoItem(int indice) {
  return switch (indice) {
    0 => Icons.replay_rounded,
    1 => Icons.local_shipping_rounded,
    2 => Icons.favorite_rounded,
    3 => Icons.air_rounded,
    4 => Icons.shield_rounded,
    _ => Icons.bolt_rounded,
  };
}

class _BotonTiro extends StatelessWidget {
  const _BotonTiro({
    required this.etiqueta,
    required this.elegido,
    required this.activo,
    required this.onPressed,
  });

  final String etiqueta;
  final bool elegido;
  final bool activo;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final fondo = elegido ? const Color(0xFFFF7A1A) : const Color(0xFF31407F);
    return Opacity(
      opacity: activo || elegido ? 1 : 0.45,
      child: Material(
        color: fondo,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: activo ? onPressed : null,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 40,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (elegido) ...[
                  const Icon(Icons.check_rounded, color: Colors.white, size: 16),
                  const SizedBox(width: 4),
                ],
                Text(
                  etiqueta,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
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

class _BotonItem extends StatelessWidget {
  const _BotonItem({
    required this.icono,
    required this.texto,
    required this.onPressed,
  });

  final IconData icono;
  final String texto;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final activo = onPressed != null;
    return Opacity(
      opacity: activo ? 1 : 0.45,
      child: Material(
        color: const Color(0xFF2A3878),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icono, size: 15, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  texto,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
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
                borderRadius: BorderRadius.circular(8),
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
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF152456),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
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
                minHeight: 5,
                backgroundColor: const Color(0xFF232857),
                color: color,
              ),
            ),
        ],
          ),
        ),
      ),
    );
  }
}
