import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/assets/cargar_mapa.dart';
import '../game/assets/game_assets.dart';
import '../game/config/game_config.dart';
import '../game/core/session/game_session.dart';
import '../game/crazy_game.dart';

/// Mapa pequeño sobre el escenario, con los jugadores y el recuadro de la cámara.
class MinimapaBatalla extends StatefulWidget {
  const MinimapaBatalla({super.key, required this.juego, required this.session});

  final CrazyGame juego;
  final GameSession session;

  @override
  State<MinimapaBatalla> createState() => _MinimapaBatallaState();
}

class _MinimapaBatallaState extends State<MinimapaBatalla>
    with SingleTickerProviderStateMixin {
  late final Ticker _reloj;

  @override
  void initState() {
    super.initState();
    _reloj = createTicker((_) {
      if (mounted) {
        setState(() {});
      }
    })..start();
  }

  @override
  void dispose() {
    _reloj.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.session.state;
    final mapa = state.mapId;
    if (!CargarMapa.conocido(mapa)) {
      return const SizedBox.shrink();
    }
    const ancho = 108.0;
    const alto = 54.0;
    final mundoW = state.terrain.width.toDouble();
    final mundoH = state.terrain.height.toDouble();
    final zoom = widget.juego.lookZoom == 0 ? 1.0 : widget.juego.lookZoom;
    final vistaW = GameConfig.viewWidth / zoom;
    final vistaH = GameConfig.viewHeight / zoom;
    final cam = widget.juego.mirada;
    final recW = (vistaW / mundoW * ancho).clamp(8.0, ancho);
    final recH = (vistaH / mundoH * alto).clamp(6.0, alto);
    final recX = ((cam.x - vistaW / 2) / mundoW * ancho).clamp(0.0, ancho - recW);
    final recY = ((cam.y - vistaH / 2) / mundoH * alto).clamp(0.0, alto - recH);

    return SizedBox(
      width: ancho,
      height: alto,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFFFF3E3), width: 1.5),
          borderRadius: BorderRadius.circular(6),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Stack(
            children: [
              Image.asset(
                'packages/crazy_game/${GameAssets.capa(mapa!, 'preview_small')}',
                width: ancho,
                height: alto,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none,
                errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF232857)),
              ),
              Positioned(
                left: recX,
                top: recY,
                child: Container(
                  width: recW,
                  height: recH,
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFFFF3E3), width: 1),
                  ),
                ),
              ),
              for (final jugador in state.players)
                Positioned(
                  left: (jugador.x / mundoW * ancho - 2).clamp(0, ancho - 4),
                  top: (jugador.y / mundoH * alto - 2).clamp(0, alto - 4),
                  child: Container(
                    width: 4,
                    height: 4,
                    color: jugador.team == 0
                        ? const Color(0xFFFF6A00)
                        : const Color(0xFF3D8BFF),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
