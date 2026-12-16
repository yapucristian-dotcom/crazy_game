import '../core/models/game_state.dart';
import '../core/models/turn_phase.dart';

enum SfxKind { shoot, explode, hurt, win, say }

/// Foto del estado para decidir qué SFX tocar. Sin Flame ni audio.
class SfxSnapshot {
  const SfxSnapshot({
    required this.phase,
    required this.hasProjectile,
    required this.hasExplosion,
    required this.hp,
    required this.speech,
  });

  factory SfxSnapshot.from(GameState state) {
    return SfxSnapshot(
      phase: state.phase,
      hasProjectile: state.projectile != null,
      hasExplosion: state.explosion != null,
      hp: [for (final player in state.players) player.hp],
      speech: [for (final player in state.players) player.speechText],
    );
  }

  final TurnPhase phase;
  final bool hasProjectile;
  final bool hasExplosion;
  final List<double> hp;
  final List<String?> speech;

  static List<SfxKind> cues(SfxSnapshot prev, SfxSnapshot next) {
    var hurt = false;
    final n = prev.hp.length < next.hp.length ? prev.hp.length : next.hp.length;
    for (var i = 0; i < n; i++) {
      if (next.hp[i] < prev.hp[i] - 0.01) {
        hurt = true;
        break;
      }
    }
    var said = false;
    final s = prev.speech.length < next.speech.length
        ? prev.speech.length
        : next.speech.length;
    for (var i = 0; i < s; i++) {
      if (_appeared(prev.speech[i], next.speech[i])) {
        said = true;
        break;
      }
    }
    return [
      if (!prev.hasProjectile && next.hasProjectile) SfxKind.shoot,
      if (!prev.hasExplosion && next.hasExplosion) SfxKind.explode,
      if (hurt) SfxKind.hurt,
      if (prev.phase != TurnPhase.gameOver && next.phase == TurnPhase.gameOver)
        SfxKind.win,
      if (said) SfxKind.say,
    ];
  }

  static bool _appeared(String? before, String? after) {
    final a = after == null || after.isEmpty;
    if (a) {
      return false;
    }
    return before != after;
  }
}
