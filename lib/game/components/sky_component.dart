import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/retro_theme.dart';
import '../config/game_config.dart';

/// Cielo de atardecer estilo GunBound: degradado azul noche → violeta →
/// naranja, estrellas, luna con halo y cordilleras lejanas entre bruma.
class SkyComponent extends PositionComponent {
  SkyComponent()
      : super(
          size: Vector2(
            GameConfig.worldWidth.toDouble(),
            GameConfig.worldHeight.toDouble(),
          ),
          anchor: Anchor.topLeft,
          priority: -2,
        );

  Picture? _cache;
  double _t = 0;

  static const _stars = <(double x, double y, double r)>[
    (48, 22, 1.4),
    (132, 58, 1.0),
    (210, 30, 1.6),
    (296, 74, 0.9),
    (372, 18, 1.2),
    (455, 52, 1.0),
    (540, 36, 1.5),
    (618, 84, 0.9),
    (702, 26, 1.3),
    (788, 60, 1.0),
    (866, 40, 1.6),
    (944, 92, 0.9),
    (1012, 30, 1.2),
    (1096, 66, 1.0),
    (1178, 44, 1.5),
    (1246, 88, 0.9),
    (160, 104, 0.8),
    (690, 112, 0.8),
    (1140, 118, 0.8),
  ];

  @override
  Future<void> onLoad() async {
    final recorder = PictureRecorder();
    _pintarFondo(Canvas(recorder));
    _cache = recorder.endRecording();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
  }

  @override
  void render(Canvas canvas) {
    final cache = _cache;
    if (cache != null) {
      canvas.drawPicture(cache);
    }
    _drawTwinkle(canvas);
  }

  @override
  void onRemove() {
    _cache?.dispose();
    _cache = null;
    super.onRemove();
  }

  void _pintarFondo(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = Gradient.linear(
          Offset.zero,
          Offset(0, size.y),
          const [
            RetroColors.skyTop,
            RetroColors.skyBandTop,
            RetroColors.skyBandMid,
            RetroColors.skyBandLow,
            RetroColors.skyBandHorizon,
            RetroColors.skyGlow,
          ],
          const [0.0, 0.22, 0.46, 0.64, 0.78, 0.9],
        ),
    );
    _drawHorizonGlow(canvas);
    _drawMoon(canvas);
    _drawStars(canvas);
    _drawMountains(canvas);
    _drawMist(canvas);
    _drawBirds(canvas);
  }

  void _drawHorizonGlow(Canvas canvas) {
    canvas.drawRect(
      Rect.fromLTWH(0, 150, size.x, 140),
      Paint()
        ..shader = Gradient.radial(
          const Offset(1040, 262),
          420,
          const [Color(0x99FFE7B0), Color(0x33FFC98A), Color(0x00FFC98A)],
          const [0.0, 0.45, 1.0],
        ),
    );
  }

  void _drawMoon(Canvas canvas) {
    const center = Offset(1040, 92);
    canvas.drawCircle(
      center,
      64,
      Paint()
        ..shader = Gradient.radial(
          center,
          64,
          const [Color(0x66FFE9B8), Color(0x22FFD98A), Color(0x00FFD98A)],
          const [0.0, 0.5, 1.0],
        ),
    );
    canvas.drawCircle(center, 26, Paint()..color = RetroColors.sun);
    canvas.drawCircle(
      center.translate(-4, -4),
      20,
      Paint()..color = RetroColors.sunCore,
    );
    final crater = Paint()..color = const Color(0x33B8801A);
    canvas.drawCircle(center.translate(8, 6), 5, crater);
    canvas.drawCircle(center.translate(-9, 9), 3.2, crater);
    canvas.drawCircle(center.translate(4, -12), 2.6, crater);
  }

  void _drawStars(Canvas canvas) {
    final paint = Paint()..color = const Color(0xCCFFFFFF);
    for (final star in _stars) {
      canvas.drawCircle(Offset(star.$1, star.$2), star.$3, paint);
    }
  }

  /// Unas pocas estrellas parpadean; el resto está en la caché.
  void _drawTwinkle(Canvas canvas) {
    final paint = Paint();
    for (var i = 0; i < _stars.length; i += 3) {
      final star = _stars[i];
      final pulse = 0.5 + 0.5 * math.sin(_t * 2.2 + i * 1.7);
      paint.color = Color.fromRGBO(255, 255, 255, 0.25 + pulse * 0.6);
      canvas.drawCircle(Offset(star.$1, star.$2), star.$3 + pulse * 0.9, paint);
    }
  }

  void _drawMountains(Canvas canvas) {
    _ridge(
      canvas,
      base: 236,
      color: RetroColors.mountainFar,
      snow: const Color(0x55FFE6D2),
      peaks: const [
        (-40, 70),
        (120, 96),
        (300, 74),
        (470, 108),
        (640, 84),
        (810, 104),
        (980, 76),
        (1140, 98),
        (1320, 70),
      ],
    );
    _ridge(
      canvas,
      base: 254,
      color: RetroColors.mountainMid,
      snow: RetroColors.mountainSnow,
      peaks: const [
        (-20, 60),
        (150, 92),
        (330, 68),
        (500, 100),
        (690, 74),
        (860, 96),
        (1030, 66),
        (1210, 92),
        (1330, 62),
      ],
    );
    _ridge(
      canvas,
      base: 268,
      color: RetroColors.mountainNear,
      snow: const Color(0x66FFE6D2),
      peaks: const [
        (60, 44),
        (260, 66),
        (520, 40),
        (760, 70),
        (1040, 46),
        (1240, 60),
      ],
    );
  }

  void _ridge(
    Canvas canvas, {
    required double base,
    required Color color,
    required Color snow,
    required List<(double x, double h)> peaks,
  }) {
    final path = Path()..moveTo(-60, base + 40);
    path.lineTo(-60, base);
    for (final peak in peaks) {
      final cx = peak.$1;
      final h = peak.$2;
      path.lineTo(cx - h * 1.3, base);
      path.quadraticBezierTo(cx - h * 0.35, base - h * 0.55, cx, base - h);
      path.quadraticBezierTo(cx + h * 0.35, base - h * 0.55, cx + h * 1.3, base);
    }
    path.lineTo(size.x + 60, base);
    path.lineTo(size.x + 60, base + 40);
    path.close();
    canvas.drawPath(path, Paint()..color = color);

    final cap = Paint()..color = snow;
    for (final peak in peaks) {
      final cx = peak.$1;
      final h = peak.$2;
      final top = Path()
        ..moveTo(cx, base - h)
        ..lineTo(cx - h * 0.22, base - h * 0.74)
        ..lineTo(cx - h * 0.08, base - h * 0.78)
        ..lineTo(cx + 0.02 * h, base - h * 0.7)
        ..lineTo(cx + h * 0.12, base - h * 0.8)
        ..lineTo(cx + h * 0.24, base - h * 0.72)
        ..close();
      canvas.drawPath(top, cap);
    }
  }

  /// Bruma cálida entre las montañas y el mar.
  void _drawMist(Canvas canvas) {
    canvas.drawRect(
      Rect.fromLTWH(0, 232, size.x, 60),
      Paint()
        ..shader = Gradient.linear(
          const Offset(0, 232),
          const Offset(0, 292),
          const [Color(0x00FFD9B8), Color(0x66FFD9B8), Color(0x22FFD9B8)],
          const [0.0, 0.6, 1.0],
        ),
    );
  }

  void _drawBirds(Canvas canvas) {
    final paint = Paint()
      ..color = const Color(0xCC1A1F3A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    const birds = <(double x, double y, double s)>[
      (210, 128, 1.0),
      (232, 136, 0.8),
      (560, 114, 1.1),
      (900, 122, 1.0),
      (918, 130, 0.7),
    ];
    for (final bird in birds) {
      final s = bird.$3;
      final path = Path()
        ..moveTo(bird.$1 - 5 * s, bird.$2)
        ..quadraticBezierTo(bird.$1 - 2.5 * s, bird.$2 - 3 * s, bird.$1, bird.$2)
        ..quadraticBezierTo(bird.$1 + 2.5 * s, bird.$2 - 3 * s, bird.$1 + 5 * s, bird.$2);
      canvas.drawPath(path, paint);
    }
  }
}
