import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/retro_theme.dart';

/// Flores y arbustos pixelados sobre las cimas, como en la referencia.
class SceneryComponent extends PositionComponent {
  SceneryComponent() : super(anchor: Anchor.topLeft, priority: 1);

  Picture? _cache;

  static const _flower = [
    '..y..',
    '.ypy.',
    '..s..',
    '..s..',
  ];

  static const _bush = [
    '..ggg..',
    '.ggggg.',
    'ggdggdg',
    '.ddddd.',
  ];

  static const _spots = <(double x, double y, bool flower)>[
    (96, 196, true),
    (148, 192, false),
    (208, 148, true),
    (248, 148, true),
    (360, 150, false),
    (620, 178, true),
    (648, 176, false),
    (672, 178, true),
    (980, 150, true),
    (1040, 148, false),
    (1088, 148, true),
    (1180, 192, true),
  ];

  @override
  Future<void> onLoad() async {
    final recorder = PictureRecorder();
    _pintar(Canvas(recorder));
    _cache = recorder.endRecording();
  }

  @override
  void render(Canvas canvas) {
    final cache = _cache;
    if (cache != null) {
      canvas.drawPicture(cache);
    }
  }

  @override
  void onRemove() {
    _cache?.dispose();
    _cache = null;
    super.onRemove();
  }

  void _pintar(Canvas canvas) {
    for (final spot in _spots) {
      if (spot.$3) {
        _stamp(canvas, _flower, spot.$1, spot.$2, 3);
      } else {
        _stamp(canvas, _bush, spot.$1, spot.$2, 3);
      }
    }
  }

  void _stamp(
    Canvas canvas,
    List<String> map,
    double originX,
    double originY,
    double pixel,
  ) {
    for (var y = 0; y < map.length; y++) {
      final row = map[y];
      for (var x = 0; x < row.length; x++) {
        final color = switch (row[x]) {
          'y' => const Color(0xFFFFE066),
          'p' => const Color(0xFFFF6BA8),
          's' => const Color(0xFF3E7A28),
          'g' => const Color(0xFF5A9A3A),
          'd' => const Color(0xFF3E7A28),
          _ => null,
        };
        if (color == null) {
          continue;
        }
        canvas.drawRect(
          Rect.fromLTWH(originX + x * pixel, originY + y * pixel, pixel, pixel),
          RetroTheme.pixelPaint(color),
        );
      }
    }
  }
}
