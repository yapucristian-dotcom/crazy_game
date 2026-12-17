import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/retro_theme.dart';
import '../assets/game_assets.dart';
import '../config/game_config.dart';
import '../core/session/game_session.dart';

/// Borde oscuro encima de cada cráter. El agujero ya está en la máscara.
class BordeCraterComponent extends Component {
  BordeCraterComponent({required this.session, required this.borde})
      : super(priority: 1);

  final GameSession session;
  final Sprite borde;
  final Paint _paint = RetroTheme.pixelPaint();

  @override
  void render(Canvas canvas) {
    for (final crater in session.state.carves) {
      final lado = crater.r * 2;
      borde.render(
        canvas,
        position: Vector2(crater.x - crater.r, crater.y - crater.r),
        size: Vector2.all(lado),
        overridePaint: _paint,
      );
    }
  }
}

/// Trozos de tierra que salen al estallar. Solo decoración.
class TrozosComponent extends Component {
  TrozosComponent({required this.session, required this.frames})
      : super(priority: 3);

  final GameSession session;
  final List<Sprite> frames;
  final List<_Trozo> _vivos = [];
  final math.Random _azar = math.Random();
  final Paint _paint = RetroTheme.pixelPaint();
  String? _firma;

  @override
  void update(double dt) {
    super.update(dt);
    final boom = session.state.explosion;
    if (boom != null) {
      final firma = '${boom.x.toStringAsFixed(0)}:${boom.y.toStringAsFixed(0)}';
      if (firma != _firma) {
        _firma = firma;
        _soltar(boom.x, boom.y);
      }
    }
    for (final trozo in _vivos) {
      trozo.vy += GameConfig.gravity * dt;
      trozo.x += trozo.vx * dt;
      trozo.y += trozo.vy * dt;
      trozo.vida -= dt;
    }
    _vivos.removeWhere((trozo) => trozo.vida <= 0);
  }

  void _soltar(double x, double y) {
    if (frames.isEmpty) {
      return;
    }
    for (var i = 0; i < 8; i++) {
      final angulo = _azar.nextDouble() * math.pi;
      final velocidad = 40 + _azar.nextDouble() * 90;
      _vivos.add(
        _Trozo(
          x: x,
          y: y,
          vx: math.cos(angulo) * velocidad * (_azar.nextBool() ? 1 : -0.4),
          vy: -math.sin(angulo) * velocidad,
          frame: i % frames.length,
          vida: 0.55,
        ),
      );
    }
  }

  @override
  void render(Canvas canvas) {
    const lado = GameAssets.trozoFrame * 2;
    for (final trozo in _vivos) {
      frames[trozo.frame].render(
        canvas,
        position: Vector2(trozo.x - lado / 2, trozo.y - lado / 2),
        size: Vector2.all(lado),
        overridePaint: _paint,
      );
    }
  }
}

class _Trozo {
  _Trozo({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.frame,
    required this.vida,
  });

  double x;
  double y;
  double vx;
  double vy;
  final int frame;
  double vida;
}
