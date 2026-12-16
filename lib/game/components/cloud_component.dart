import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/retro_theme.dart';
import '../config/game_config.dart';

/// Nube esponjosa estilo GunBound: bolas solapadas, sombra rosada por abajo
/// y brillo arriba. Va a la deriva y reaparece por el otro lado del mapa.
class CloudComponent extends PositionComponent {
  CloudComponent({
    required Vector2 position,
    this.pixelSize = 3,
    this.speed = 6,
  }) : super(
          position: position,
          size: Vector2(30 * pixelSize, 12 * pixelSize),
          anchor: Anchor.center,
          priority: 1,
        );

  /// Escala de la nube. Se conserva el nombre por compatibilidad.
  final double pixelSize;

  /// Píxeles por segundo hacia la derecha.
  final double speed;

  Picture? _cache;

  /// La nube nunca cambia, así que se graba una sola vez.
  @override
  Future<void> onLoad() async {
    final recorder = PictureRecorder();
    _pintar(Canvas(recorder));
    _cache = recorder.endRecording();
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.x += speed * dt;
    final margin = size.x;
    if (position.x - margin > GameConfig.worldWidth) {
      position.x = -margin;
    }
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
    final s = pixelSize;
    final shade = Paint()..color = RetroColors.cloudShade.withValues(alpha: 0.9);
    final fill = Paint()..color = RetroColors.cloud;
    final glow = Paint()..color = const Color(0x88FFFFFF);

    const bumps = <(double x, double y, double r)>[
      (6, 8, 4.2),
      (11, 5.5, 5.6),
      (17, 5, 6.0),
      (23, 7, 4.8),
      (14, 8.5, 5.0),
      (9, 9, 3.6),
      (20, 9, 3.8),
    ];

    for (final b in bumps) {
      canvas.drawCircle(Offset(b.$1 * s, (b.$2 + 1.2) * s), b.$3 * s, shade);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4 * s, 8.4 * s, 22 * s, 3.4 * s),
        Radius.circular(2 * s),
      ),
      shade,
    );
    for (final b in bumps) {
      canvas.drawCircle(Offset(b.$1 * s, b.$2 * s), b.$3 * s, fill);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4 * s, 7.2 * s, 22 * s, 3.4 * s),
        Radius.circular(2 * s),
      ),
      fill,
    );
    canvas.drawCircle(Offset(12 * s, 3.6 * s), 2.2 * s, glow);
    canvas.drawCircle(Offset(17.5 * s, 2.6 * s), 2.6 * s, glow);
  }
}
