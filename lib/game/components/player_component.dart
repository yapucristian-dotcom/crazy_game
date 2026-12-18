import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../theme/retro_theme.dart';
import '../art/cat_figure.dart';
import '../assets/game_assets.dart';
import '../config/game_config.dart';
import '../core/models/player_state.dart';
import '../core/models/turn_phase.dart';
import '../core/session/game_session.dart';
import '../core/session/snapshot_game_session.dart';
import 'suavizado_vista.dart';

/// Gato de un jugador. Solo lee [GameSession]; no mueve ni dispara.
class PlayerComponent extends PositionComponent {
  PlayerComponent({
    required this.session,
    required this.playerId,
  })  : _cat = CatFigure(team: session.state.playerById(playerId).team),
        super(
          size: Vector2.all(GameAssets.catDisplaySize),
          anchor: Anchor.bottomCenter,
          priority: 2,
        );

  final GameSession session;
  final PlayerId playerId;
  final CatFigure _cat;

  double _walkPhase = 0;

  final Paint _barrelFill = Paint()
    ..color = RetroColors.barrel
    ..isAntiAlias = true;
  final Paint _barrelShade = Paint()
    ..color = RetroColors.barrelShade
    ..isAntiAlias = true;
  final Paint _barrelHighlight = Paint()
    ..color = RetroColors.barrelHighlight
    ..strokeWidth = 0.85
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  final Paint _barrelStroke = Paint()
    ..color = RetroColors.barrelOutline
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.85
    ..isAntiAlias = true;
  final Paint _barrelBore = Paint()
    ..color = RetroColors.barrelBore
    ..isAntiAlias = true;
  final Paint _hpBackPaint = Paint()
    ..color = RetroColors.hpBack
    ..isAntiAlias = true;
  final Paint _hpFillPaint = Paint()..isAntiAlias = true;
  final Paint _hpGlossPaint = Paint()
    ..color = const Color(0x66FFFFFF)
    ..isAntiAlias = true;
  final Paint _hpBorderPaint = Paint()
    ..color = const Color(0xFF0A1020)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.1
    ..isAntiAlias = true;
  final Paint _arrowFill = Paint()
    ..color = RetroColors.gold
    ..isAntiAlias = true;
  final Paint _arrowStroke = Paint()
    ..color = RetroColors.goldDark
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;
  final Paint _tagFill = Paint()
    ..color = const Color(0xCC0A1020)
    ..isAntiAlias = true;
  final Paint _tagStroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0
    ..isAntiAlias = true;

  TextPainter? _tagPainter;
  String? _tagTexto;
  Color? _tagColor;
  double _arrowPhase = 0;
  double _hpVisto = -1;
  double _golpe = 0;
  final SuavizadoVista _vista = SuavizadoVista();

  PlayerState get _player => session.state.playerById(playerId);

  ui.Image? _imagen(String ruta) {
    final juego = findGame();
    if (juego == null || !juego.images.containsKey(ruta)) {
      return null;
    }
    return juego.images.fromCache(ruta);
  }

  ui.Image? _hoja(PlayerState player) {
    if (player.coraza) {
      final conCasco = _imagen(GameAssets.mobileCoraza(player.mobile));
      if (conCasco != null) {
        return conCasco;
      }
    }
    return _imagen(GameAssets.mobile(player.mobile));
  }

  /// Michi-Sat, encima del platillo. La hoja del mobile no lo trae.
  void _pintarSatelite(Canvas canvas, PlayerState player) {
    if (player.mobile != 'gatelite') {
      return;
    }
    final hoja = _imagen(GameAssets.satelite);
    if (hoja == null) {
      return;
    }
    final frame = !player.isAlive
        ? 4
        : player.id == session.state.activePlayerId &&
                session.state.phase == TurnPhase.projectileFlight
            ? ((session.state.tick ~/ 8) % 2 == 0 ? 2 : 3)
            : (session.state.tick ~/ 20) % 2;
    final escala = size.x / 64;
    final ancho = GameAssets.sateliteFrameAncho * escala;
    final alto = GameAssets.sateliteFrameAlto * escala;
    final izquierda = (size.x - ancho) / 2;
    final arriba = -alto * 0.85;
    canvas.drawImageRect(
      hoja,
      Rect.fromLTWH(frame * GameAssets.sateliteFrameAncho, 0, GameAssets.sateliteFrameAncho, GameAssets.sateliteFrameAlto),
      Rect.fromLTWH(izquierda, arriba, ancho, alto),
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  @override
  void onRemove() {
    _tagPainter?.dispose();
    _tagPainter = null;
    super.onRemove();
  }

  @override
  void update(double dt) {
    super.update(dt);
    final player = _player;
    final metaX = player.x;
    final metaY = player.y + GameConfig.playerRadius;
    final vista = session;
    if (vista is SnapshotGameSession) {
      _vista.seguir(
        metaX,
        metaY,
        dt,
        propio: playerId == vista.localPlayerId,
        alInstante: vista.pintaAlInstante(playerId),
      );
      position.setValues(_vista.x, _vista.y);
    } else {
      position.setValues(metaX, metaY);
    }
    _arrowPhase += dt * 5;
    if (_hpVisto >= 0 && player.hp < _hpVisto) {
      _golpe = 0.4;
    }
    _hpVisto = player.hp;
    if (_golpe > 0) {
      _golpe -= dt;
    }
    if (player.isAlive && player.walking) {
      _walkPhase += dt * math.pi * 2 / 0.28;
    } else if (!player.walking) {
      _walkPhase = 0;
    }
  }

  @override
  void render(Canvas canvas) {
    final player = _player;
    final pose = !player.isAlive
        ? CatPose.dead
        : player.walking
            ? CatPose.walk
            : CatPose.idle;

    final centro = Offset(size.x / 2, size.y - GameConfig.playerRadius);
    canvas.save();
    canvas.translate(centro.dx, centro.dy);
    canvas.rotate(player.pendiente);
    canvas.translate(-centro.dx, -centro.dy);
    final hoja = _hoja(player);
    if (hoja != null) {
      final frame = !player.isAlive
          ? 5
          : _golpe > 0
              ? 4
              : player.id == session.state.activePlayerId &&
                      session.state.phase == TurnPhase.projectileFlight
                  ? 2
                  : (session.state.tick ~/ 20) % 2;
      canvas.save();
      if (player.facing < 0) {
        canvas.translate(size.x, 0);
        canvas.scale(-1, 1);
      }
      canvas.drawImageRect(
        hoja,
        Rect.fromLTWH(frame * 64, 0, 64, 64),
        Rect.fromLTWH(0, 0, size.x, size.y),
        Paint()..filterQuality = FilterQuality.none,
      );
      _pintarSatelite(canvas, player);
      canvas.restore();
    } else {
      canvas.save();
      if (player.facing < 0) {
        canvas.translate(size.x, 0);
        canvas.scale(-1, 1);
      }
      _cat.paint(
        canvas,
        Size(size.x, size.y),
        pose: pose,
        walkPhase: _walkPhase,
      );
      canvas.restore();
    }
    canvas.restore();

    if (player.isAlive) {
      _drawBarrel(canvas, player.angleRad);
    }
    _drawTag(canvas, player);
    if (player.isAlive &&
        session.state.phase != TurnPhase.gameOver &&
        session.state.activePlayerId == playerId) {
      _drawTurnArrow(canvas);
    }
  }

  /// Cañón de metal gris. Sale del pecho para no tapar la cara; la boca
  /// coincide con [GameConfig.barrelLength], que es de donde sale la bala.
  void _drawBarrel(Canvas canvas, double angleRad) {
    final origin = Offset(
      size.x / 2,
      size.y - GameConfig.playerRadius,
    );
    const start = 7.0;
    final tip = GameConfig.barrelLength;

    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(-angleRad);

    final breech = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(start + 1.1, 0), width: 5.4, height: 5.1),
      const Radius.circular(1.5),
    );
    final tube = RRect.fromRectAndRadius(
      Rect.fromLTRB(start + 2.2, -1.75, tip - 1.1, 1.75),
      const Radius.circular(1.2),
    );
    final muzzle = RRect.fromRectAndRadius(
      Rect.fromLTRB(tip - 2.5, -2.3, tip + 0.35, 2.3),
      const Radius.circular(0.7),
    );

    canvas.drawRRect(breech.shift(const Offset(0.15, 0.35)), _barrelShade);
    canvas.drawRRect(breech, _barrelFill);
    canvas.drawRRect(breech, _barrelStroke);

    canvas.drawRRect(tube.shift(const Offset(0, 0.45)), _barrelShade);
    canvas.drawRRect(tube, _barrelFill);
    canvas.drawRRect(tube, _barrelStroke);
    canvas.drawLine(
      Offset(start + 3.2, -1.05),
      Offset(tip - 2.0, -1.05),
      _barrelHighlight,
    );

    canvas.drawRRect(muzzle.shift(const Offset(0, 0.25)), _barrelShade);
    canvas.drawRRect(muzzle, _barrelFill);
    canvas.drawRRect(muzzle, _barrelStroke);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(tip - 0.15, 0), width: 1.7, height: 2.6),
      _barrelBore,
    );

    canvas.restore();
  }

  /// Como en GunBound: nombre en el color del equipo sobre una placa oscura
  /// y, debajo, la barra de vida que va de verde a rojo.
  void _drawTag(Canvas canvas, PlayerState player) {
    final team = RetroColors.ofTeam(player.team);
    final hp = (player.hp / GameConfig.maxHp).clamp(0.0, 1.0);

    final painter = _painterDelNombre(player.tag, player.isAlive ? team : RetroColors.deadFill);
    const padX = 3.6;
    const padY = 1.5;
    final pillW = painter.width + padX * 2;
    final pillH = painter.height + padY * 2;
    final pillLeft = size.x / 2 - pillW / 2;
    final pillTop = size.y + 2.4;
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTWH(pillLeft, pillTop, pillW, pillH),
      const Radius.circular(3),
    );
    _tagStroke.color = player.isAlive ? team.withValues(alpha: 0.8) : RetroColors.deadOutline;
    canvas.drawRRect(pill, _tagFill);
    canvas.drawRRect(pill, _tagStroke);
    painter.paint(canvas, Offset(pillLeft + padX, pillTop + padY));

    const barW = 34.0;
    const barH = 4.2;
    final barLeft = (size.x - barW) / 2;
    final barTop = pillTop + pillH + 1.8;
    final barRect = Rect.fromLTWH(barLeft, barTop, barW, barH);
    canvas.drawRRect(
      RRect.fromRectAndRadius(barRect, const Radius.circular(1.4)),
      _hpBackPaint,
    );
    if (hp > 0) {
      _hpFillPaint.color = RetroColors.hpColor(hp);
      final fill = Rect.fromLTWH(barLeft + 0.6, barTop + 0.6, (barW - 1.2) * hp, barH - 1.2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(fill, const Radius.circular(1)),
        _hpFillPaint,
      );
      canvas.drawRect(
        Rect.fromLTWH(fill.left, fill.top, fill.width, fill.height * 0.4),
        _hpGlossPaint,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(barRect, const Radius.circular(1.4)),
      _hpBorderPaint,
    );
  }

  /// El nombre casi nunca cambia, asi que se maqueta una vez. Rehacerlo en
  /// cada frame dejaba un `TextPainter` sin liberar 60 veces por segundo.
  TextPainter _painterDelNombre(String texto, Color color) {
    final cacheado = _tagPainter;
    if (cacheado != null && _tagTexto == texto && _tagColor == color) {
      return cacheado;
    }
    cacheado?.dispose();
    final painter = TextPainter(
      text: TextSpan(
        text: texto,
        style: TextStyle(
          fontSize: 6.4,
          height: 1,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
          color: color,
          fontFamily: RetroTheme.fontFamily,
          shadows: const [Shadow(color: Color(0xAA000000), offset: Offset(0.5, 0.6))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    _tagPainter = painter;
    _tagTexto = texto;
    _tagColor = color;
    return painter;
  }

  /// Flecha dorada que bota sobre el gato al que le toca, como en GunBound.
  void _drawTurnArrow(Canvas canvas) {
    final bob = math.sin(_arrowPhase) * 2.2;
    final tipY = -6.0 + bob;
    final cx = size.x / 2;
    final arrow = Path()
      ..moveTo(cx, tipY)
      ..lineTo(cx - 5.5, tipY - 7)
      ..lineTo(cx - 2.2, tipY - 7)
      ..lineTo(cx - 2.2, tipY - 12)
      ..lineTo(cx + 2.2, tipY - 12)
      ..lineTo(cx + 2.2, tipY - 7)
      ..lineTo(cx + 5.5, tipY - 7)
      ..close();
    canvas.drawPath(arrow.shift(const Offset(0.6, 0.9)), Paint()..color = const Color(0x66000000));
    canvas.drawPath(arrow, _arrowFill);
    canvas.drawPath(arrow, _arrowStroke);
  }
}
