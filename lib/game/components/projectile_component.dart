import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/retro_theme.dart';
import '../assets/game_assets.dart';
import '../core/models/projectile_state.dart';
import '../core/session/game_session.dart';
import '../core/session/snapshot_game_session.dart';
import 'suavizado_vista.dart';

/// Dibuja cada proyectil en vuelo con la hoja de su mobile.
class ProjectileComponent extends Component {
  ProjectileComponent({
    required this.session,
    required this.hojas,
  }) : super(priority: 4);

  final GameSession session;
  final Map<String, List<Sprite>> hojas;
  final Paint _paint = RetroTheme.pixelPaint();
  final List<SuavizadoVista> _vistas = [];

  @override
  void update(double dt) {
    super.update(dt);
    final tiros = session.state.enVuelo;
    final vista = session;
    if (vista is! SnapshotGameSession) {
      return;
    }
    while (_vistas.length < tiros.length) {
      _vistas.add(SuavizadoVista());
    }
    if (_vistas.length > tiros.length) {
      _vistas.removeRange(tiros.length, _vistas.length);
    }
    final propio = vista.previendoDisparoPropio;
    for (var i = 0; i < tiros.length; i++) {
      final tiro = tiros[i];
      final alInstante = propio && tiro.owner == vista.localPlayerId;
      _vistas[i].seguir(
        tiro.x,
        tiro.y,
        dt,
        propio: false,
        alInstante: alInstante,
      );
      if (!alInstante) {
        _vistas[i].adelantar(tiro.vx, tiro.vy, dt);
      }
    }
  }

  /// Posición que se está pintando del primer proyectil, o null si no hay.
  ({double x, double y})? get posicionDibujada {
    if (_vistas.isEmpty) {
      return null;
    }
    return (x: _vistas.first.x, y: _vistas.first.y);
  }

  @override
  void render(Canvas canvas) {
    final tiros = session.state.enVuelo;
    final suave = session is SnapshotGameSession;
    for (var i = 0; i < tiros.length; i++) {
      final tiro = tiros[i];
      final x = suave && i < _vistas.length ? _vistas[i].x : tiro.x;
      final y = suave && i < _vistas.length ? _vistas[i].y : tiro.y;
      _pintar(canvas, tiro, x, y);
    }
  }

  void _pintar(Canvas canvas, ProjectileState tiro, double x, double y) {
    final dueno = session.state.tryPlayerById(tiro.owner);
    final id = dueno?.mobile ?? 'ovillotanque';
    final hoja = hojas[id] ?? hojas['ovillotanque'];
    if (hoja == null || hoja.isEmpty) {
      return;
    }
    final frame = hoja[(tiro.shot - 1).clamp(0, hoja.length - 1)];
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(math.atan2(tiro.vy, tiro.vx));
    frame.render(
      canvas,
      position: Vector2(-GameAssets.proyectilFrame / 2, -GameAssets.proyectilFrame / 2),
      size: Vector2.all(GameAssets.proyectilFrame),
      overridePaint: _paint,
    );
    canvas.restore();
  }
}
