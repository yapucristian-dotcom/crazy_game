import 'dart:ui' as ui;

import 'package:crazy_game/game/components/terrain_component.dart';
import 'package:crazy_game/game/core/models/terrain_mask.dart';
import 'package:crazy_game/game/core/systems/terrain_system.dart';
import 'package:flutter_test/flutter_test.dart';

Future<List<int>> _bytes(ui.Image image) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  return data!.buffer.asUint8List().toList();
}

/// Suelo grueso: interesa que quede roca sólida por debajo del cráter, que es
/// justo la que cambia de color al quedar más cerca de la nueva superficie.
TerrainMask _mapa() =>
    TerrainMask.flatGround(width: 320, height: 200, groundTopY: 30);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('repintar solo el crater da el mismo mapa que rehacerlo entero',
      () async {
    final sistema = TerrainSystem();
    final parcial = _mapa();
    final completo = _mapa();

    final componente = TerrainComponent(mask: parcial);
    await componente.onLoad();

    // Dos crateres solapados y uno aparte: el rectangulo sucio se une.
    const crateres = [
      (140.0, 90.0, 26.0),
      (158.0, 98.0, 20.0),
      (60.0, 80.0, 18.0),
    ];
    for (final (x, y, r) in crateres) {
      sistema.carveCircle(parcial, x, y, r);
      sistema.carveCircle(completo, x, y, r);
      componente.markDirtyArea(x, y, r);
    }

    final referencia = TerrainComponent(mask: completo);
    await referencia.onLoad();

    final tras = await componente.rebuildNow();
    final esperado = await referencia.rebuildNow();

    expect(await _bytes(tras!), await _bytes(esperado!));
  });

  test('un crater en el borde no se sale del mapa', () async {
    final sistema = TerrainSystem();
    final mapa = _mapa();
    final componente = TerrainComponent(mask: mapa);
    await componente.onLoad();

    sistema.carveCircle(mapa, 2, 90, 30);
    componente.markDirtyArea(2, 90, 30);

    expect(await componente.rebuildNow(), isNotNull);
  });
}
