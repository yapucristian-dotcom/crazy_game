import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/core/models/sello_crater.dart';
import 'package:crazy_game/game/core/models/terrain_mask.dart';
import 'package:crazy_game/game/core/systems/terrain_system.dart';

void main() {
  test('carveCircle deja un agujero circular en la máscara', () {
    final mask = TerrainMask.flatGround(
      width: 80,
      height: 80,
      groundTopY: 0,
    );
    expect(mask.isSolid(40, 40), isTrue);

    TerrainSystem().carveCircle(mask, 40, 40, 10);

    expect(mask.isSolid(40, 40), isFalse);
    expect(mask.isSolid(40, 46), isFalse);
    expect(mask.isSolid(4, 4), isTrue);
  });

  test('abrir respeta el alfa del sello y no el círculo entero', () {
    final mask = TerrainMask.flatGround(width: 20, height: 20, groundTopY: 0);
    SelloCrater.fijar(Uint8List.fromList([255, 0, 0, 0]), 2);
    addTearDown(SelloCrater.limpiar);

    TerrainSystem().abrir(mask, 4, 4, 2);

    expect(mask.isSolid(3, 3), isFalse);
    expect(mask.isSolid(5, 3), isTrue);
    expect(mask.isSolid(0, 0), isTrue);
  });
}
