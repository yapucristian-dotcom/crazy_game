import '../models/terrain_mask.dart';

/// Recorta el terreno. La máscara es la fuente de verdad.
class TerrainSystem {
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
}
