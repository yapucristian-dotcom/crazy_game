import 'dart:typed_data';

import '../models/sello_crater.dart';
import '../models/terrain_mask.dart';

/// Recorta el terreno. La máscara es la fuente de verdad.
class TerrainSystem {
  /// Círculo si el sello no está cargado. Si está, la forma de `crater_mask_48`
  /// escalada al radio del tiro. Anfitrión e invitado usan el mismo sello.
  void abrir(TerrainMask mask, double centerX, double centerY, double radius) {
    final alfa = SelloCrater.alfa;
    final lado = SelloCrater.lado;
    if (alfa == null || lado < 2) {
      carveCircle(mask, centerX, centerY, radius);
      return;
    }
    _estampar(mask, centerX, centerY, radius, alfa, lado);
  }

  void carveCircle(
    TerrainMask mask,
    double centerX,
    double centerY,
    double radius,
  ) {
    final minX = (centerX - radius).floor();
    final maxX = (centerX + radius).ceil();
    final minY = (centerY - radius).floor();
    final maxY = (centerY + radius).ceil();
    final radiusSquared = radius * radius;

    for (var y = minY; y <= maxY; y++) {
      for (var x = minX; x <= maxX; x++) {
        final dx = x + 0.5 - centerX;
        final dy = y + 0.5 - centerY;
        if (dx * dx + dy * dy <= radiusSquared) {
          mask.setSolid(x, y, false);
        }
      }
    }
  }

  void _estampar(
    TerrainMask mask,
    double centerX,
    double centerY,
    double radius,
    Uint8List alfa,
    int lado,
  ) {
    if (radius <= 0) {
      return;
    }
    final diam = radius * 2;
    final minX = (centerX - radius).floor();
    final maxX = (centerX + radius).ceil();
    final minY = (centerY - radius).floor();
    final maxY = (centerY + radius).ceil();
    final origenX = centerX - radius;
    final origenY = centerY - radius;

    for (var y = minY; y <= maxY; y++) {
      for (var x = minX; x <= maxX; x++) {
        final u = (x + 0.5 - origenX) / diam;
        final v = (y + 0.5 - origenY) / diam;
        if (u < 0 || v < 0 || u >= 1 || v >= 1) {
          continue;
        }
        final sx = (u * lado).floor().clamp(0, lado - 1);
        final sy = (v * lado).floor().clamp(0, lado - 1);
        if (alfa[sy * lado + sx] > 0) {
          mask.setSolid(x, y, false);
        }
      }
    }
  }
}
