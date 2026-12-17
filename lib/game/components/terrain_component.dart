import 'dart:async';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../theme/retro_theme.dart';
import '../core/models/terrain_mask.dart';

/// Pinta el terreno desde la máscara, con una [ui.Image] cacheada.
///
/// Solo se regenera cuando la máscara cambia (nueva partida o explosión).
class TerrainComponent extends PositionComponent {
  TerrainComponent({required TerrainMask mask, Uint8List? suelo})
      : _mask = mask,
        super(
          size: Vector2(mask.width.toDouble(), mask.height.toDouble()),
          anchor: Anchor.topLeft,
        ) {
    _suelo = suelo;
  }

  /// Paleta tipo GunBound: césped brillante con borde claro, tierra cálida y
  /// roca violácea al fondo, con contorno oscuro en cualquier borde.
  static const int _grassDepth = 10;
  static const int _grassLip = 0xFFD8FF7A;
  static const int _grass = 0xFF7EDC3C;
  static const int _grassDark = 0xFF52B424;
  static const int _grassEdge = 0xFF2A5A14;
  static const int _dirt = 0xFFD9955A;
  static const int _dirtMid = 0xFFB87242;
  static const int _dirtDark = 0xFF8A4E2A;
  static const int _dirtEdge = 0xFF3A2016;
  static const int _rock = 0xFF5A3E5C;

  /// Margen alrededor de un cráter que hay que repintar: al abrir un hueco
  /// cambian también las celdas vecinas (bordes) y las de debajo, que pasan a
  /// estar más cerca de la superficie y cambian de color.
  static const int _carveMargin = _grassDepth + 6;

  TerrainMask _mask;
  Uint8List? _suelo;
  ui.Image? _cache;
  Uint8List? _pixels;
  bool _fullDirty = true;
  bool _rebuildQueued = false;
  int _dirtyLeft = 0;
  int _dirtyTop = 0;
  int _dirtyRight = -1;
  int _dirtyBottom = -1;

  final Paint _paint = RetroTheme.pixelPaint();

  TerrainMask get mask => _mask;

  bool get _hasPartial => _dirtyRight >= _dirtyLeft && _dirtyBottom >= _dirtyTop;

  bool get _needsRebuild => _fullDirty || _hasPartial;

  /// Píxeles RGBA del suelo. Donde la máscara ya no es sólida, el pixel queda
  /// transparente y se ve el cráter.
  void usarSuelo(Uint8List? pixeles) {
    _suelo = pixeles;
    markDirty();
  }

  void useMask(TerrainMask mask) {
    if (identical(_mask, mask)) {
      return;
    }
    _mask = mask;
    _pixels = null;
    size = Vector2(mask.width.toDouble(), mask.height.toDouble());
    markDirty();
  }

  void markDirty() {
    _fullDirty = true;
  }

  /// Repinta solo lo que toca un cráter. El mapa completo son ~460.000 celdas y
  /// rehacerlo entero en cada explosión provocaba un tirón por turno.
  void markDirtyArea(double cx, double cy, double radius) {
    if (_fullDirty) {
      return;
    }
    _growDirty(
      (cx - radius).floor() - _carveMargin,
      (cy - radius).floor() - _carveMargin,
      (cx + radius).ceil() + _carveMargin,
      (cy + radius).ceil() + _carveMargin,
    );
  }

  void _growDirty(int left, int top, int right, int bottom) {
    final l = left.clamp(0, _mask.width - 1);
    final t = top.clamp(0, _mask.height - 1);
    final r = right.clamp(0, _mask.width - 1);
    final b = bottom.clamp(0, _mask.height - 1);
    if (!_hasPartial) {
      _dirtyLeft = l;
      _dirtyTop = t;
      _dirtyRight = r;
      _dirtyBottom = b;
      return;
    }
    if (l < _dirtyLeft) {
      _dirtyLeft = l;
    }
    if (t < _dirtyTop) {
      _dirtyTop = t;
    }
    if (r > _dirtyRight) {
      _dirtyRight = r;
    }
    if (b > _dirtyBottom) {
      _dirtyBottom = b;
    }
  }

  void _clearDirty() {
    _fullDirty = false;
    _dirtyLeft = 0;
    _dirtyTop = 0;
    _dirtyRight = -1;
    _dirtyBottom = -1;
  }

  @override
  Future<void> onLoad() async {
    await _rebuild();
  }

  /// Fuerza la reconstrucción pendiente y devuelve la imagen resultante, para
  /// poder comparar en test el repintado parcial con el completo.
  @visibleForTesting
  Future<ui.Image?> rebuildNow() async {
    await _rebuild();
    return _cache;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_needsRebuild && !_rebuildQueued) {
      _rebuildQueued = true;
      _rebuild().whenComplete(() {
        _rebuildQueued = false;
      });
    }
  }

  @override
  void render(Canvas canvas) {
    final image = _cache;
    if (image == null) {
      return;
    }
    canvas.drawImage(image, Offset.zero, _paint);
  }

  @override
  void onRemove() {
    _cache?.dispose();
    _cache = null;
    _pixels = null;
    super.onRemove();
  }

  Future<void> _rebuild() async {
    final pixels = _buffer();
    if (_fullDirty) {
      _paintRegion(pixels, _mask, _suelo, 0, 0, _mask.width - 1, _mask.height - 1);
    } else {
      _paintRegion(
        pixels,
        _mask,
        _suelo,
        _dirtyLeft,
        _dirtyTop,
        _dirtyRight,
        _dirtyBottom,
      );
    }
    // Antes del await: si llega otro cráter mientras se decodifica la imagen,
    // debe quedar marcado y provocar una pasada nueva, no perderse.
    _clearDirty();
    final image = await _decodePixels(pixels, _mask.width, _mask.height);
    _cache?.dispose();
    _cache = image;
  }

  /// El búfer se reutiliza entre reconstrucciones: son ~1,8 MB y crear uno
  /// nuevo por explosión disparaba el recolector de basura.
  Uint8List _buffer() {
    final actual = _pixels;
    final necesario = _mask.width * _mask.height * 4;
    if (actual != null && actual.length == necesario) {
      return actual;
    }
    final nuevo = Uint8List(necesario);
    _pixels = nuevo;
    _fullDirty = true;
    return nuevo;
  }

  static void _paintRegion(
    Uint8List pixels,
    TerrainMask mask,
    Uint8List? suelo,
    int left,
    int top,
    int right,
    int bottom,
  ) {
    final usaSuelo = suelo != null && suelo.length == mask.width * mask.height * 4;
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        final offset = (y * mask.width + x) * 4;
        if (!mask.isSolid(x, y)) {
          _writeArgb(pixels, offset, 0);
        } else if (usaSuelo) {
          pixels[offset] = suelo[offset];
          pixels[offset + 1] = suelo[offset + 1];
          pixels[offset + 2] = suelo[offset + 2];
          pixels[offset + 3] = suelo[offset + 3];
        } else {
          _writeArgb(pixels, offset, _colorForCell(mask, x, y));
        }
      }
    }
  }

  static int _colorForCell(TerrainMask mask, int x, int y) {
    final depth = _depthFromSurface(mask, x, y);
    final airAbove = !mask.isSolid(x, y - 1);
    final isEdge = airAbove ||
        !mask.isSolid(x - 1, y) ||
        !mask.isSolid(x + 1, y) ||
        !mask.isSolid(x, y + 1);
    final speckle = ((x * 13) + (y * 7)) & 7 == 0;
    final blade = airAbove && ((x + y * 3) & 3 == 0);

    if (isEdge && depth <= _grassDepth) {
      return airAbove && blade ? _grassLip : _grassEdge;
    }
    if (isEdge) {
      return _dirtEdge;
    }
    if (airAbove) {
      return blade ? _grassLip : _grass;
    }
    if (depth <= 3) {
      return _grass;
    }
    if (depth <= _grassDepth) {
      return speckle ? _grassDark : _grass;
    }
    if (depth <= 22) {
      final band = (y ~/ 5) & 1 == 0;
      return speckle
          ? _dirtDark
          : band
              ? _dirt
              : _dirtMid;
    }
    if (depth <= 48) {
      return speckle ? _rock : _dirtMid;
    }
    return speckle ? _dirtDark : _rock;
  }

  static int _depthFromSurface(TerrainMask mask, int x, int y) {
    var depth = 1;
    for (var ny = y - 1; ny >= 0 && mask.isSolid(x, ny); ny--) {
      depth++;
      if (depth > _grassDepth) {
        return depth;
      }
    }
    return depth;
  }

  static void _writeArgb(Uint8List pixels, int offset, int argb) {
    pixels[offset] = (argb >> 16) & 0xFF;
    pixels[offset + 1] = (argb >> 8) & 0xFF;
    pixels[offset + 2] = argb & 0xFF;
    pixels[offset + 3] = (argb >> 24) & 0xFF;
  }

  static Future<ui.Image> _decodePixels(
    Uint8List pixels,
    int width,
    int height,
  ) {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      width,
      height,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    return completer.future;
  }
}
