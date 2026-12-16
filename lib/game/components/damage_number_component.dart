import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../theme/retro_theme.dart';
import '../config/game_config.dart';
import '../core/models/player_state.dart';
import '../core/session/game_session.dart';

/// Números de daño flotantes. Solo lee HP; no calcula explosiones.
class DamageNumberComponent extends PositionComponent {
  DamageNumberComponent({required this.session})
      : super(
          size: Vector2(
            GameConfig.worldWidth.toDouble(),
            GameConfig.worldHeight.toDouble(),
          ),
          anchor: Anchor.topLeft,
          priority: 6,
        );

  final GameSession session;
  final List<_Floater> _floaters = [];
  final Map<PlayerId, double> _hp = {};

  static const _life = 0.9;

  @override
  void update(double dt) {
    super.update(dt);
    _spawnFromHp();
    for (final floater in _floaters) {
      floater.age += dt;
      floater.y -= 28 * dt;
    }
    _floaters.removeWhere((f) => f.age >= _life);
  }

  void _spawnFromHp() {
    for (final player in session.state.players) {
      _maybeSpawn(player, _hp[player.id]);
      _hp[player.id] = player.hp;
    }
  }

  void _maybeSpawn(PlayerState player, double? previous) {
    if (previous == null) {
      return;
    }
    final drop = hpDrop(previous, player.hp);
    if (drop == null) {
      return;
    }
    _floaters.add(
      _Floater(
        amount: drop,
        x: player.x,
        y: player.y - GameConfig.playerRadius - 16,
        color: RetroColors.ofTeam(player.team),
      ),
    );
  }

  /// Números grandes con borde oscuro que "saltan" al aparecer, como el daño
  /// de GunBound. El color va de amarillo a rojo según el golpe.
  @override
  void render(Canvas canvas) {
    for (final floater in _floaters) {
      final fade = (1 - floater.age / _life).clamp(0.0, 1.0);
      final pop = floater.age < 0.18 ? 1.0 + (0.18 - floater.age) * 3.5 : 1.0;
      final fuerte = floater.amount >= 35;
      final fill = fuerte ? const Color(0xFFFF5A3C) : const Color(0xFFFFE066);
      final painter = TextPainter(
        text: TextSpan(
          text: '-${floater.amount}',
          style: TextStyle(
            fontFamily: RetroTheme.fontFamily,
            fontSize: 13 * pop,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
            color: fill.withValues(alpha: fade),
            shadows: [
              for (final shadow in RetroTheme.outlineShadows())
                Shadow(
                  color: shadow.color.withValues(alpha: fade),
                  offset: shadow.offset * pop,
                ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(floater.x - painter.width / 2, floater.y - painter.height / 2),
      );
      painter.dispose();
    }
  }
}

class _Floater {
  _Floater({
    required this.amount,
    required this.x,
    required this.y,
    required this.color,
  });

  final int amount;
  double x;
  double y;
  double age = 0;
  final Color color;
}

int? hpDrop(double previous, double next) {
  final drop = (previous - next).round();
  return drop > 0 ? drop : null;
}
