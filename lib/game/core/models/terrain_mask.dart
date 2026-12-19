import 'dart:math' as math;
import 'dart:typed_data';

import '../../config/game_config.dart';

/// Máscara de ocupación del escenario: 1 byte por celda (sólido / aire).
///
/// Es la fuente de verdad del terreno. El dibujo y las explosiones leen y
/// escriben aquí; no se usa Flame.
class TerrainMask {
  TerrainMask({required this.width, required this.height})
      : cells = Uint8List(width * height);

  factory TerrainMask.flatGround({
    required int width,
    required int height,
    required int groundTopY,
  }) {
    final mask = TerrainMask(width: width, height: height);
    final top = groundTopY.clamp(0, height);
    for (var y = top; y < height; y++) {
      final row = y * width;
      mask.cells.fillRange(row, row + width, solid);
    }
    return mask;
  }

  /// Isla ancha en forma de W + plataforma central. Más ancha que la vista.
  factory TerrainMask.valleyIsland({
    required int width,
    required int height,
  }) {
    final mask = TerrainMask(width: width, height: height);
    const thickness = 84;
    const airBelow = 14;
    for (var x = 0; x < width; x++) {
      final t = width <= 1 ? 0.0 : x / (width - 1);
      final surfaceY = _valleySurfaceY(t).clamp(0, height - 1);
      final bottom = math.min(surfaceY + thickness, height - airBelow);
      for (var y = surfaceY; y < bottom; y++) {
        mask.cells[y * width + x] = solid;
      }
    }
    _stampPlatform(
      mask,
      left: (width * 0.445).round(),
      right: (width * 0.555).round(),
      top: 186,
      thick: 18,
    );
    return mask;
  }

  static int _valleySurfaceY(double t) {
    const keys = <(double, double)>[
      (0.00, 200),
      (0.08, 198),
      (0.13, 160),
      (0.17, 154),
      (0.24, 154),
      (0.32, 214),
      (0.40, 270),
      (0.50, 278),
      (0.60, 270),
      (0.68, 214),
      (0.76, 154),
      (0.83, 154),
      (0.87, 160),
      (0.92, 198),
      (1.00, 200),
    ];
    for (var i = 0; i < keys.length - 1; i++) {
      final a = keys[i];
      final b = keys[i + 1];
      if (t >= a.$1 && t <= b.$1) {
        final u = (t - a.$1) / (b.$1 - a.$1);
        return (a.$2 + (b.$2 - a.$2) * u).round();
      }
    }
    return keys.last.$2.round();
  }

  static void _stampPlatform(
    TerrainMask mask, {
    required int left,
    required int right,
    required int top,
    required int thick,
  }) {
    final x0 = left.clamp(0, mask.width);
    final x1 = right.clamp(0, mask.width);
    final y0 = top.clamp(0, mask.height);
    final y1 = (top + thick).clamp(0, mask.height);
    for (var y = y0; y < y1; y++) {
      final row = y * mask.width;
      mask.cells.fillRange(row + x0, row + x1, solid);
    }
  }

  /// Colina suave (coseno): más baja en los lados, más alta en el centro.
  factory TerrainMask.simpleHill({
    required int width,
    required int height,
    required int baseY,
    required int amplitude,
  }) {
    final mask = TerrainMask(width: width, height: height);
    for (var x = 0; x < width; x++) {
      final surfaceY = _hillSurfaceY(
        x: x,
        width: width,
        baseY: baseY,
        amplitude: amplitude,
      ).clamp(0, height);
      for (var y = surfaceY; y < height; y++) {
        mask.cells[y * width + x] = solid;
      }
    }
    return mask;
  }

  static int _hillSurfaceY({
    required int x,
    required int width,
    required int baseY,
    required int amplitude,
  }) {
    final t = width <= 1 ? 0.0 : x / (width - 1);
    final hill = (1 - math.cos(2 * math.pi * t)) / 2;
    return (baseY - amplitude * hill).round();
  }

  /// Sólido donde el alfa del suelo es mayor que cero. Un byte por celda.
  factory TerrainMask.fromAlpha({
    required int width,
    required int height,
    required Uint8List alpha,
  }) {
    final mask = TerrainMask(width: width, height: height);
    final total = width * height;
    for (var i = 0; i < total; i++) {
      mask.cells[i] = i < alpha.length && alpha[i] > 0 ? solid : air;
    }
    return mask;
  }

  static const int air = 0;
  static const int solid = 1;

  final int width;
  final int height;
  final Uint8List cells;

  /// Copia independiente. El suelo cacheado no puede compartir celdas con
  /// la partida: cada cráter las perfora.
  TerrainMask copia() {
    final otra = TerrainMask(width: width, height: height);
    otra.cells.setAll(0, cells);
    return otra;
  }

  int _index(int x, int y) => y * width + x;

  bool inBounds(int x, int y) =>
      x >= 0 && y >= 0 && x < width && y < height;

  bool isSolid(int x, int y) {
    if (!inBounds(x, y)) {
      return false;
    }
    return cells[_index(x, y)] == solid;
  }

  bool isSolidAt(double worldX, double worldY) =>
      isSolid(worldX.floor(), worldY.floor());

  void setSolid(int x, int y, bool value) {
    if (!inBounds(x, y)) {
      return;
    }
    cells[_index(x, y)] = value ? solid : air;
  }

  /// Primera celda sólida de la columna, o [height] si no hay suelo.
  int surfaceYAt(int x) {
    final column = x.clamp(0, width - 1);
    for (var y = 0; y < height; y++) {
      if (cells[_index(column, y)] == solid) {
        return y;
      }
    }
    return height;
  }

  /// Techos de cada losa (aire arriba, sólido aquí). Sirve para spawn y caminar.
  List<int> ledgesAt(int x) {
    final column = x.clamp(0, width - 1);
    final ledges = <int>[];
    for (var y = 0; y < height; y++) {
      if (cells[_index(column, y)] != solid) {
        continue;
      }
      if (y == 0 || cells[_index(column, y - 1)] != solid) {
        ledges.add(y);
      }
    }
    return ledges;
  }

  /// Suelo relevante a la altura [fromY]: techo si estás arriba, valle si estás debajo.
  int surfaceYNear(int x, double fromY, {required double maxClimb}) {
    final column = x.clamp(0, width - 1);
    var y = (fromY - maxClimb).floor().clamp(0, height - 1);
    if (isSolid(column, y)) {
      while (y > 0 && isSolid(column, y - 1)) {
        y--;
      }
      return y;
    }
    for (; y < height; y++) {
      if (isSolid(column, y)) {
        return y;
      }
    }
    return height;
  }

  /// Ángulo del suelo bajo [x], en radianes de pantalla.
  /// Positivo si la cuesta baja hacia la derecha. Cero si no hay suelo cerca.
  double pendienteEn(double x, double desdeY) {
    final base = surfaceYNear(
      x.round(),
      desdeY,
      maxClimb: GameConfig.maxClimbPx,
    );
    if (base >= height) {
      return 0;
    }
    const paso = 8;
    final izquierda = _techoCerca((x - paso).round(), base);
    final derecha = _techoCerca((x + paso).round(), base);
    if (izquierda == null || derecha == null) {
      return 0;
    }
    final angulo = math.atan2(derecha - izquierda, paso * 2);
    const limite = 50 * math.pi / 180;
    return angulo.clamp(-limite, limite);
  }

  /// Techo de la columna más cercano a [referencia], para leer la pendiente
  /// sin saltar a un techo lejano.
  int? _techoCerca(int x, int referencia) {
    if (x < 0 || x >= width) {
      return null;
    }
    final inicio = referencia.clamp(0, height - 1);
    int? mejor;
    var distancia = 29;
    for (var d = 0; d <= 28; d++) {
      for (final y in [inicio - d, inicio + d]) {
        if (y < 0 || y >= height || !isSolid(x, y)) {
          continue;
        }
        if (y > 0 && isSolid(x, y - 1)) {
          continue;
        }
        if (d < distancia) {
          distancia = d;
          mejor = y;
        }
      }
      if (mejor != null && d > distancia) {
        break;
      }
    }
    return mejor;
  }
}
