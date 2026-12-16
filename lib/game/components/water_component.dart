import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/retro_theme.dart';
import '../config/game_config.dart';

/// Mar del atardecer con reflejo de la luna y olas. Va detrás del terreno.
class WaterComponent extends PositionComponent {
  WaterComponent()
      : super(
          size: Vector2(
            GameConfig.worldWidth.toDouble(),
            GameConfig.worldHeight.toDouble(),
          ),
          anchor: Anchor.topLeft,
          priority: -1,
        );

  static const double _waterTop = 274;
  double _t = 0;

  final Paint _body = Paint();
  final Paint _wave = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  final Paint _sparkle = Paint()..isAntiAlias = true;

  @override
  void onMount() {
    super.onMount();
    _body.shader = Gradient.linear(
      const Offset(0, _waterTop),
      Offset(0, size.y),
      const [
        RetroColors.waterLite,
        RetroColors.water,
        RetroColors.waterDeep,
        Color(0xFF0E1A48),
      ],
      const [0.0, 0.25, 0.7, 1.0],
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
  }

  @override
  void render(Canvas canvas) {
    final h = size.y - _waterTop;
    if (h <= 0) {
      return;
    }
    canvas.drawRect(Rect.fromLTWH(0, _waterTop, size.x, h), _body);
    _drawMoonReflection(canvas);
    _drawWaves(canvas);
    _drawShoreFoam(canvas);
    _drawWaterfall(canvas);
  }

  /// Reflejo cálido bajo la luna, roto en franjas que ondulan.
  void _drawMoonReflection(Canvas canvas) {
    const cx = 1040.0;
    for (var i = 0; i < 9; i++) {
      final y = _waterTop + 6 + i * 8.5;
      final wobble = math.sin(_t * 1.8 + i * 0.9) * 6;
      final w = 70.0 - i * 5;
      final alpha = (0.45 - i * 0.045).clamp(0.05, 1.0);
      _sparkle.color = Color.fromRGBO(255, 226, 170, alpha);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx + wobble, y), width: w, height: 2.6),
          const Radius.circular(1.3),
        ),
        _sparkle,
      );
    }
  }

  void _drawWaves(Canvas canvas) {
    for (var row = 0; row < 6; row++) {
      final y = _waterTop + 14 + row * 13.0;
      final phase = _t * (1.2 + row * 0.15) + row * 1.3;
      final alpha = (0.32 - row * 0.04).clamp(0.05, 1.0);
      _wave.color = Color.fromRGBO(200, 228, 255, alpha);
      final path = Path();
      var first = true;
      for (var x = -20.0; x <= size.x + 20; x += 10) {
        final yy = y + math.sin(x / 38 + phase) * 1.6;
        if (first) {
          path.moveTo(x, yy);
          first = false;
        } else {
          path.lineTo(x, yy);
        }
      }
      canvas.drawPath(path, _wave);
    }
    _sparkle.color = const Color(0x77FFFFFF);
    for (var i = 0; i < 26; i++) {
      final x = (i * 97.0 + _t * 14) % (size.x + 40) - 20;
      final y = _waterTop + 22 + (i * 37) % 60;
      final blink = 0.5 + 0.5 * math.sin(_t * 3 + i);
      canvas.drawRect(
        Rect.fromCenter(center: Offset(x, y), width: 4 + blink * 3, height: 1.4),
        _sparkle,
      );
    }
  }

  /// Espuma clara en la línea del agua.
  void _drawShoreFoam(Canvas canvas) {
    final foam = Paint()..color = RetroColors.waterFoam.withValues(alpha: 0.85);
    final shift = (_t * 18) % 40;
    for (var x = -40.0; x < size.x + 40; x += 40) {
      final w = 14 + math.sin(x / 40 + _t) * 4;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + shift, _waterTop - 1, w, 2.4),
          const Radius.circular(1.2),
        ),
        foam,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(0, _waterTop, size.x, 3),
      Paint()..color = const Color(0x55FFFFFF),
    );
  }

  void _drawWaterfall(Canvas canvas) {
    const x = 1128.0;
    const top = 158.0;
    final core = Paint()..color = const Color(0x99C8E6FF);
    final drop = Paint()..color = const Color(0xCCF0F8FF);
    final mist = Paint()..color = const Color(0x55FFFFFF);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(x - 1, top, 12, _waterTop - top),
        const Radius.circular(3),
      ),
      core,
    );
    for (var i = 0; i < 6; i++) {
      final y = top + ((_t * 90 + i * 22) % (_waterTop - top));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + 2 + (i % 3) * 2.2, y, 2.4, 9),
          const Radius.circular(1.2),
        ),
        drop,
      );
    }
    canvas.drawOval(const Rect.fromLTWH(x - 12, _waterTop - 6, 36, 12), mist);
    canvas.drawOval(const Rect.fromLTWH(x - 4, _waterTop + 2, 20, 8), mist);
  }
}
