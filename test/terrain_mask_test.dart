import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/core/models/terrain_mask.dart';

void main() {
  test('simpleHill es más alta en el centro que en los bordes', () {
    final mask = TerrainMask.simpleHill(
      width: 640,
      height: 360,
      baseY: 250,
      amplitude: 95,
    );

    expect(mask.surfaceYAt(0), greaterThan(mask.surfaceYAt(320)));
    expect(mask.isSolid(320, 10), isFalse);
    expect(mask.isSolid(0, 300), isTrue);
  });

  test('valleyIsland tiene cimas, valle y plataforma flotante', () {
    final mask = TerrainMask.valleyIsland(width: 1280, height: 360);

    final leftPeak = mask.surfaceYAt(220);
    final valleyFloor = mask.surfaceYAt(500);
    final platform = mask.surfaceYAt(640);
    final rightPeak = mask.surfaceYAt(1060);
    expect(valleyFloor, greaterThan(leftPeak + 80));
    expect(valleyFloor, greaterThan(rightPeak + 80));
    expect(platform, lessThan(valleyFloor - 40));
    expect(mask.isSolid(640, 10), isFalse);
    expect(mask.isSolid(640, 190), isTrue);
    expect(mask.isSolid(640, 230), isFalse);
  });

  test('surfaceYNear distingue el techo del valle debajo', () {
    final mask = TerrainMask.valleyIsland(width: 1280, height: 360);
    final roof = mask.surfaceYNear(640, 176, maxClimb: 6);
    final under = mask.surfaceYNear(640, 268, maxClimb: 6);
    expect(roof, lessThan(200));
    expect(under, greaterThan(240));
    expect(mask.ledgesAt(640).length, greaterThanOrEqualTo(2));
  });

  test('surfaceYAt devuelve height si la columna está vacía', () {
    final mask = TerrainMask(width: 8, height: 8);
    expect(mask.surfaceYAt(3), 8);
  });
}
