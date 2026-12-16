import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/retro_theme.dart';

enum CatPose { idle, walk, dead }

/// Gato de dibujo vectorial (perfil a la derecha). Escala bien con el zoom.
class CatFigure {
  CatFigure({required this.team}) : female = team != 0;

  final int team;
  final bool female;

  final Paint _fill = Paint()..isAntiAlias = true;
  final Paint _stroke = Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;
  final Paint _soft = Paint()..isAntiAlias = true;

  static const _muzzle = Color(0xFFFFF3E4);
  static const _innerEar = Color(0xFFFFB3C6);
  static const _nose = Color(0xFFFF6B8A);
  static const _eyeWhite = Color(0xFFFFFFF4);
  static const _pupil = Color(0xFF1A2230);
  static const _iris = Color(0xFF3DCC6E);

  void paint(
    Canvas canvas,
    Size size, {
    required CatPose pose,
    double walkPhase = 0,
  }) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }

    final dead = pose == CatPose.dead;
    final walking = pose == CatPose.walk;
    final fur = dead
        ? RetroColors.deadFill
        : female
            ? const Color(0xFFFF5AA8)
            : const Color(0xFF3D8CFF);
    final shade = dead
        ? RetroColors.deadOutline
        : female
            ? const Color(0xFFC43D7E)
            : const Color(0xFF1E5AD4);
    final belly = dead
        ? const Color(0xFFD0D4D8)
        : female
            ? const Color(0xFFFFD4E6)
            : const Color(0xFFC8DEFF);
    final outline = dead
        ? const Color(0xFF3A3F46)
        : female
            ? const Color(0xFF7A2458)
            : const Color(0xFF163A86);

    canvas.save();
    canvas.scale(size.width / 48, size.height / 48);

    final step = walking ? math.sin(walkPhase) : 0.0;
    final bounce = walking ? (1 - math.cos(walkPhase * 2)) * 0.8 : 0.0;
    if (dead) {
      canvas.translate(0, 3.4);
      canvas.scale(1, 0.88);
    }

    _stroke
      ..color = outline
      ..strokeWidth = 1.4;

    _drawShadow(canvas);
    _drawTail(canvas, fur, shade, walkPhase, walking, dead);
    _drawLeg(canvas, const Offset(17.6, 40.6), -step, fur, shade, far: true);
    _drawLeg(canvas, const Offset(29.8, 40.8), step * 0.5, fur, shade, far: true);
    _drawLeg(canvas, const Offset(20.2, 40.0), step, fur, shade);
    _drawLeg(canvas, const Offset(31.6, 40.2), -step * 0.7, fur, shade);

    canvas.save();
    canvas.translate(0, -bounce);
    _drawBody(canvas, fur, shade, belly);
    _drawHead(canvas, fur, shade, outline, dead);
    if (female && !dead) {
      _drawBow(canvas);
    }
    canvas.restore();
    canvas.restore();
  }

  void _drawShadow(Canvas canvas) {
    _soft.color = const Color(0x2A000000);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(24, 45.6), width: 20, height: 3.6),
      _soft,
    );
  }

  void _drawTail(
    Canvas canvas,
    Color fur,
    Color shade,
    double walkPhase,
    bool walking,
    bool dead,
  ) {
    final sway = dead
        ? -5.0
        : walking
            ? math.sin(walkPhase) * 2.8
            : 0.0;
    final tail = Path()
      ..moveTo(16.2, 32.8)
      ..cubicTo(9.0, 33.4, 5.2 + sway, 24.0, 8.4 + sway, 14.2)
      ..cubicTo(9.4 + sway, 11.2, 13.0 + sway, 11.6, 12.6 + sway, 14.8)
      ..cubicTo(12.0 + sway, 20.6, 14.2, 27.4, 18.8, 32.2)
      ..close();
    _fill.color = shade;
    canvas.drawPath(tail, _fill);
    _fill.color = fur;
    canvas.drawPath(tail, _fill);
    canvas.drawPath(tail, _stroke);
  }

  void _drawLeg(
    Canvas canvas,
    Offset hip,
    double step,
    Color fur,
    Color shade, {
    bool far = false,
  }) {
    final dx = step * 2.0;
    final lift = math.max(0.0, -step) * 2.2;
    final foot = Offset(hip.dx + dx, hip.dy - lift);
    final paw = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: foot,
        width: far ? 3.8 : 4.6,
        height: far ? 7.2 : 8.2,
      ),
      const Radius.circular(2.3),
    );
    _fill.color = far ? shade : fur;
    canvas.drawRRect(paw, _fill);
    canvas.drawRRect(paw, _stroke);
    if (far) {
      return;
    }
    _fill.color = _muzzle;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(foot.dx + 0.15, foot.dy + 2.7),
        width: 3.2,
        height: 2.1,
      ),
      _fill,
    );
  }

  void _drawBody(Canvas canvas, Color fur, Color shade, Color belly) {
    final body = Rect.fromCenter(
      center: const Offset(22.8, 32.8),
      width: 23.0,
      height: 16.4,
    );
    _fill.color = shade;
    canvas.drawOval(body.shift(const Offset(-0.9, 0.8)), _fill);
    _fill.color = fur;
    canvas.drawOval(body, _fill);
    canvas.drawOval(body, _stroke);
    _fill.color = belly;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(24.8, 35.2), width: 13.2, height: 8.6),
      _fill,
    );
  }

  void _drawHead(
    Canvas canvas,
    Color fur,
    Color shade,
    Color outline,
    bool dead,
  ) {
    const head = Offset(31.6, 19.8);
    const radius = 10.2;

    _drawEar(
      canvas,
      const Offset(25.2, 14.0),
      const Offset(27.2, 4.6),
      const Offset(31.4, 12.6),
      fur,
    );
    _drawEar(
      canvas,
      const Offset(33.0, 12.4),
      const Offset(36.8, 3.6),
      const Offset(41.0, 13.4),
      fur,
    );

    _fill.color = shade;
    canvas.drawCircle(head.translate(-0.6, 0.5), radius, _fill);
    _fill.color = fur;
    canvas.drawCircle(head, radius, _fill);
    canvas.drawCircle(head, radius, _stroke);

    _soft.color = const Color(0x33FFFFFF);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(28.4, 15.2), width: 5.6, height: 3.2),
      _soft,
    );

    _fill.color = _muzzle;
    final muzzle = Rect.fromCenter(
      center: const Offset(36.8, 22.6),
      width: 9.6,
      height: 7.6,
    );
    canvas.drawOval(muzzle, _fill);
    canvas.drawOval(muzzle, _stroke..strokeWidth = 1.15);
    _stroke.strokeWidth = 1.4;

    if (female && !dead) {
      _soft.color = const Color(0x55FF8AB0);
      canvas.drawCircle(const Offset(33.8, 23.6), 1.55, _soft);
    }

    _drawFace(canvas, outline, dead);
  }

  void _drawEar(Canvas canvas, Offset a, Offset tip, Offset b, Color fur) {
    final ear = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(tip.dx, tip.dy, b.dx, b.dy)
      ..close();
    _fill.color = fur;
    canvas.drawPath(ear, _fill);
    canvas.drawPath(ear, _stroke);

    final mid = Offset(
      (a.dx + tip.dx + b.dx) / 3,
      (a.dy + tip.dy + b.dy) / 3,
    );
    Offset inset(Offset p, double t) => Offset.lerp(p, mid, t)!;
    final inner = Path()
      ..moveTo(inset(a, 0.42).dx, inset(a, 0.42).dy)
      ..quadraticBezierTo(
        inset(tip, 0.28).dx,
        inset(tip, 0.28).dy,
        inset(b, 0.42).dx,
        inset(b, 0.42).dy,
      )
      ..close();
    _fill.color = _innerEar;
    canvas.drawPath(inner, _fill);
  }

  void _drawFace(Canvas canvas, Color outline, bool dead) {
    const eye = Offset(31.4, 18.4);
    final eyeRect = Rect.fromCenter(center: eye, width: 5.8, height: 6.2);
    _fill.color = _eyeWhite;
    canvas.drawOval(eyeRect, _fill);
    canvas.drawOval(eyeRect, _stroke..strokeWidth = 1.15);
    _stroke.strokeWidth = 1.4;

    if (dead) {
      _stroke
        ..color = outline
        ..strokeWidth = 1.3;
      canvas.drawLine(eye.translate(-1.6, -1.5), eye.translate(1.7, 1.6), _stroke);
      canvas.drawLine(eye.translate(1.6, -1.5), eye.translate(-1.7, 1.6), _stroke);
      _stroke.strokeWidth = 1.4;
    } else {
      _fill.color = _pupil;
      canvas.drawOval(
        Rect.fromCenter(center: eye.translate(0.45, 0.2), width: 2.8, height: 3.8),
        _fill,
      );
      _fill.color = _iris;
      canvas.drawOval(
        Rect.fromCenter(center: eye.translate(0.45, 0.45), width: 1.35, height: 2.0),
        _fill,
      );
      _fill.color = Colors.white;
      canvas.drawCircle(eye.translate(-0.85, -1.05), 1.05, _fill);
      if (female) {
        _stroke
          ..color = outline
          ..strokeWidth = 1.0;
        canvas.drawLine(
          eye.translate(2.4, -1.9),
          eye.translate(3.6, -2.8),
          _stroke,
        );
        canvas.drawLine(
          eye.translate(2.6, -0.4),
          eye.translate(3.8, -0.5),
          _stroke,
        );
        _stroke.strokeWidth = 1.4;
      }
    }

    _fill.color = _nose;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(41.2, 21.8), width: 2.6, height: 2.0),
        const Radius.circular(0.8),
      ),
      _fill,
    );

    _stroke
      ..color = outline
      ..strokeWidth = 1.1;
    canvas.drawLine(const Offset(41.2, 22.7), const Offset(41.2, 24.2), _stroke);
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(40.2, 24.2), width: 2.4, height: 1.8),
      0.15,
      2.4,
      false,
      _stroke,
    );
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(42.2, 24.2), width: 2.2, height: 1.6),
      0.4,
      2.0,
      false,
      _stroke,
    );

    _stroke.strokeWidth = 0.8;
    canvas.drawLine(const Offset(38.8, 23.0), const Offset(35.2, 21.8), _stroke);
    canvas.drawLine(const Offset(38.9, 23.8), const Offset(35.0, 24.0), _stroke);
    canvas.drawLine(const Offset(38.8, 24.6), const Offset(35.4, 25.6), _stroke);
    _stroke.strokeWidth = 1.4;
  }

  void _drawBow(Canvas canvas) {
    _fill.color = const Color(0xFFE23B3B);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(24.0, 10.0), width: 5.2, height: 4.0),
      _fill,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(20.4, 10.4), width: 4.8, height: 3.8),
      _fill,
    );
    canvas.drawCircle(const Offset(22.3, 10.3), 1.35, _fill);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(24.0, 10.0), width: 5.2, height: 4.0),
      _stroke..strokeWidth = 1.05,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(20.4, 10.4), width: 4.8, height: 3.8),
      _stroke,
    );
    _stroke.strokeWidth = 1.4;
    _fill.color = const Color(0xFFFFF1A8);
    canvas.drawCircle(const Offset(22.3, 10.0), 0.5, _fill);
  }
}

/// Retrato del menú u otras pantallas Flutter.
class CatPortrait extends StatelessWidget {
  const CatPortrait({
    super.key,
    required this.team,
    this.size = 88,
  });

  final int team;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _CatPortraitPainter(team: team),
    );
  }
}

class _CatPortraitPainter extends CustomPainter {
  _CatPortraitPainter({required this.team});

  final int team;

  @override
  void paint(Canvas canvas, Size size) {
    CatFigure(team: team).paint(canvas, size, pose: CatPose.idle);
  }

  @override
  bool shouldRepaint(covariant _CatPortraitPainter oldDelegate) {
    return oldDelegate.team != team;
  }
}
