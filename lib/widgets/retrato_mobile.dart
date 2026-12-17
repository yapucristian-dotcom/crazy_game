import 'package:flutter/material.dart';

import '../game/assets/game_assets.dart';

/// Primer cuadro del mobile, el de reposo. La hoja trae seis cuadros de 64.
class RetratoMobile extends StatelessWidget {
  const RetratoMobile({super.key, required this.id, this.lado = 112});

  final String id;
  final double lado;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF232857),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFF3E3), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: SizedBox(
          width: lado,
          height: lado,
          child: ClipRect(
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1 / 6,
              child: Image.asset(
                'packages/crazy_game/${GameAssets.mobile(id)}',
                width: lado * 6,
                height: lado,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none,
                errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF171A3D)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
