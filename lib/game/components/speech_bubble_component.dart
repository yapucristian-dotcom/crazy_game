import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../theme/retro_theme.dart';
import '../config/game_config.dart';
import '../core/session/game_session.dart';

/// Nubecita de cómic. Solo lee [GameSession]; no envía texto.
class SpeechBubbleComponent extends PositionComponent {
  SpeechBubbleComponent({required this.session})
      : super(
          size: Vector2(
            GameConfig.worldWidth.toDouble(),
            GameConfig.worldHeight.toDouble(),
          ),
          anchor: Anchor.topLeft,
          priority: 5,
        );

  final GameSession session;

  final Paint _fill = Paint()
    ..color = RetroColors.paper
    ..isAntiAlias = true;
  final Paint _shadow = Paint()
    ..color = const Color(0x55000000)
    ..isAntiAlias = true;
  final Paint _stroke = Paint()
    ..color = const Color(0xFF2A2F4A)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2
    ..isAntiAlias = true;
  final Map<String, TextPainter> _painters = {};

  @override
  void onRemove() {
    _vaciarPainters();
    super.onRemove();
  }

  @override
  void render(Canvas canvas) {
    final tick = session.state.tick;
    for (final player in session.state.players) {
      if (!player.isSpeakingAt(tick)) {
        continue;
      }
      _drawBubble(
        canvas,
        text: player.speechText!,
        at: Offset(player.x, player.y - GameConfig.playerRadius - 8),
      );
    }
  }

  void _drawBubble(Canvas canvas, {required String text, required Offset at}) {
    final painter = _painterDe(text);

    const padX = 5.0;
    const padY = 3.0;
    const tail = 5.0;
    final w = painter.width + padX * 2;
    final h = painter.height + padY * 2;
    var left = at.dx - w / 2;
    var top = at.dy - h - tail;
    left = left.clamp(2.0, GameConfig.worldWidth - w - 2);
    top = top.clamp(2.0, GameConfig.worldHeight - h - tail - 2.0);

    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, w, h),
      const Radius.circular(5),
    );
    canvas.drawRRect(body.shift(const Offset(1, 1.4)), _shadow);
    canvas.drawRRect(body, _fill);
    canvas.drawRRect(body, _stroke);

    final tipX = at.dx.clamp(left + 8, left + w - 8);
    final tailPath = Path()
      ..moveTo(tipX - 4, top + h - 1)
      ..lineTo(tipX, top + h + tail)
      ..lineTo(tipX + 4, top + h - 1)
      ..close();
    canvas.drawPath(tailPath, _fill);
    canvas.drawPath(tailPath, _stroke);

    painter.paint(canvas, Offset(left + padX, top + padY));
  }

  /// Una burbuja vive unos tres segundos, o sea ~180 frames con el mismo texto.
  /// Maquetarlo en cada uno era tirar trabajo (y memoria nativa) a la basura.
  TextPainter _painterDe(String text) {
    final existente = _painters[text];
    if (existente != null) {
      return existente;
    }
    if (_painters.length >= 4) {
      _vaciarPainters();
    }
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: RetroTheme.fontFamily,
          fontSize: 8,
          height: 1.15,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1F2440),
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: 90);
    _painters[text] = painter;
    return painter;
  }

  void _vaciarPainters() {
    for (final painter in _painters.values) {
      painter.dispose();
    }
    _painters.clear();
  }
}
