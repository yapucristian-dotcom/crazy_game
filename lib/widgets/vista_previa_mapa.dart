import 'package:flutter/material.dart';

import '../game/assets/game_assets.dart';
import '../game/core/models/nombres_mapa.dart';
import '../theme/retro_theme.dart';

/// Dibujo del mapa, para verlo al elegirlo. No se pinta durante la partida.
class VistaPreviaMapa extends StatelessWidget {
  const VistaPreviaMapa({super.key, required this.mapa});

  final String mapa;

  @override
  Widget build(BuildContext context) {
    if (mapa != 'bahia_bigote' && mapa != 'tejados_lima' && mapa != NombresMapa.crazy) {
      return const SizedBox.shrink();
    }
    return AspectRatio(
      aspectRatio: 2,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFFFF3E3), width: 1.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: mapa == NombresMapa.crazy
              ? const CustomPaint(
                  painter: _PintorIsla(),
                  child: SizedBox.expand(),
                )
              : Image.asset(
                  'packages/crazy_game/${GameAssets.capa(mapa, 'preview')}',
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.none,
                  errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF232857)),
                ),
        ),
      ),
    );
  }
}

/// La isla en W del primer mapa, a escala del recuadro de selección.
class _PintorIsla extends CustomPainter {
  const _PintorIsla();

  static const _cima = <(double, double)>[
    (0.00, 200 / 360),
    (0.08, 198 / 360),
    (0.13, 160 / 360),
    (0.17, 154 / 360),
    (0.24, 154 / 360),
    (0.32, 214 / 360),
    (0.40, 270 / 360),
    (0.50, 278 / 360),
    (0.60, 270 / 360),
    (0.68, 214 / 360),
    (0.76, 154 / 360),
    (0.83, 154 / 360),
    (0.87, 160 / 360),
    (0.92, 198 / 360),
    (1.00, 200 / 360),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final cielo = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(
      cielo,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            RetroColors.skyCleanTop,
            RetroColors.skyCleanBottom,
          ],
        ).createShader(cielo),
    );
    const agua = 274 / 360;
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * agua, size.width, size.height * (1 - agua)),
      Paint()..color = RetroColors.waterCleanTop,
    );

    final isla = Path()..moveTo(0, size.height * _cima.first.$2);
    for (final punto in _cima) {
      isla.lineTo(size.width * punto.$1, size.height * punto.$2);
    }
    for (final punto in _cima.reversed) {
      final base = (punto.$2 + 84 / 360).clamp(0.0, 1 - 14 / 360);
      isla.lineTo(size.width * punto.$1, size.height * base);
    }
    isla.close();
    canvas.drawPath(isla, Paint()..color = const Color(0xFFD9955A));
    canvas.drawPath(
      isla,
      Paint()
        ..color = const Color(0xFF7EDC3C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.height * 0.045,
    );

    const techo = 186 / 360;
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.445,
        size.height * techo,
        size.width * 0.11,
        size.height * (18 / 360),
      ),
      Paint()..color = const Color(0xFF7EDC3C),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
