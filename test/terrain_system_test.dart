import 'package:flutter_test/flutter_test.dart';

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
}
