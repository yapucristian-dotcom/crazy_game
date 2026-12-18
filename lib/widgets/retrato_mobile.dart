import 'package:flutter/material.dart';

import '../game/assets/game_assets.dart';

/// Primer cuadro del mobile, el de reposo. La hoja trae seis cuadros de 64.
class RetratoMobile extends StatelessWidget {
  const RetratoMobile({super.key, required this.id, this.lado = 112, this.coraza = false});

  final String id;
  final double lado;
  final bool coraza;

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
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: lado * 6,
              maxWidth: lado * 6,
              minHeight: lado,
              maxHeight: lado,
              child: Image.asset(
                'packages/crazy_game/${coraza ? GameAssets.mobileCoraza(id) : GameAssets.mobile(id)}',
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
