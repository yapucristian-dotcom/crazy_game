import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/retro_theme.dart';
import '../core/aim/trajectory_preview.dart';
import '../core/models/mobile_catalogo.dart';
import '../core/models/turn_phase.dart';
import '../core/session/game_session.dart';

/// Puntos de la parábola en el turno. Solo pinta; no dispara.
///
/// Estilo GunBound: bolitas blancas con halo del color del equipo, que se
/// van apagando cuanto más lejos del cañón.
class AimPreviewComponent extends Component {
  AimPreviewComponent({required this.session}) : super(priority: 1);

  final GameSession session;

  final Paint _haloPaint = Paint()..isAntiAlias = true;
  final Paint _corePaint = Paint()..isAntiAlias = true;

  @override
  void render(Canvas canvas) {
    final state = session.state;
    if (state.phase != TurnPhase.idleTurn) {
      return;
    }
    final player = state.activePlayer;
    if (!player.isAlive) {
      return;
    }

    final tiro = CatalogoMobiles.de(player.mobile).tiro(player.selectedShot);
    final dots = TrajectoryPreview.sample(
      player: player,
      terrain: state.terrain,
      wind: player.windBlock ? 0 : state.wind,
      windFactor: tiro.factorViento,
      gravityScale: tiro.gravedad,
      rayo: tiro.rayo,
    );
    final color = RetroColors.ofPlayer(player.id);

    for (var i = 0; i < dots.length; i++) {
      final fade = 1.0 - i / dots.length;
      final radius = 1.3 + fade * 1.3;
      final center = Offset(dots[i].x, dots[i].y);
      _haloPaint.color = color.withValues(alpha: 0.25 + fade * 0.45);
      canvas.drawCircle(center, radius + 1.4, _haloPaint);
      _corePaint.color = Color.fromRGBO(255, 255, 255, 0.35 + fade * 0.6);
      canvas.drawCircle(center, radius, _corePaint);
    }
  }
}
