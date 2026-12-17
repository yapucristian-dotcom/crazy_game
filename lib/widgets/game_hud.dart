import 'package:flutter/material.dart';

import '../game/core/models/game_state.dart';

/// Barra sobre el escenario: salir, reloj, marca, viento y sonido.
/// El turno y el ángulo viven en el panel de abajo.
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
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7EC8F0), Color(0xFFB7E4FB)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
        child: Row(
          children: [
            _SalirPill(onPressed: onBack),
            const SizedBox(width: 8),
            _RelojTurno(segundos: state.turnSecondsLeft),
            const Expanded(child: _MarcaCrazy()),
            _VientoCaja(viento: state.wind),
            if (onToggleMute != null) ...[
              const SizedBox(width: 8),
              Tooltip(
                message: muted ? 'Activar sonido' : 'Silenciar',
                child: _SonidoBoton(
                  muted: muted,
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

class _SalirPill extends StatelessWidget {
  const _SalirPill({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Salir de la partida',
      child: Material(
        color: const Color(0xFFE23B4A),
        borderRadius: BorderRadius.circular(18),
        elevation: 2,
        shadowColor: const Color(0x55B42330),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(18),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.logout_rounded, color: Colors.white, size: 16),
                SizedBox(width: 4),
                Text(
                  'Salir',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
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

class _RelojTurno extends StatelessWidget {
  const _RelojTurno({required this.segundos});

  final int segundos;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xFFFF8A1E),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Color(0x33C45A00), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: Text(
            '$segundos',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }
}

class _MarcaCrazy extends StatelessWidget {
  const _MarcaCrazy();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('🐱', style: TextStyle(fontSize: 20, height: 1)),
        Text(
          'CRAZYCAT',
          style: TextStyle(
            color: Color(0xFFFF7A18),
            fontWeight: FontWeight.w900,
            fontSize: 13,
            letterSpacing: 0.6,
            height: 1.05,
          ),
        ),
      ],
    );
  }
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
            : Icons.remove_rounded;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF24356E),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Viento',
              style: TextStyle(
                color: Color(0xFFD5E2FF),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(flecha, color: const Color(0xFF8EB6FF), size: 14),
                const SizedBox(width: 2),
                Text(
                  viento.abs().toStringAsFixed(0),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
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

class _SonidoBoton extends StatelessWidget {
  const _SonidoBoton({required this.muted, required this.onPressed});

  final bool muted;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: muted ? 'Activar sonido' : 'Silenciar',
      child: Material(
        color: const Color(0xFF3D6DFF),
        borderRadius: BorderRadius.circular(14),
        elevation: 2,
        shadowColor: const Color(0x443D6DFF),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}
