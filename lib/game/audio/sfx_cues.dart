import '../core/models/game_state.dart';
import '../core/models/turn_phase.dart';

enum SfxKind { shoot, explode, hurt, win, say, bounce, ss, item, wind }

/// Foto del estado para decidir qué SFX tocar. Sin Flame ni audio.
class SfxSnapshot {
  const SfxSnapshot({
    required this.phase,
    required this.hasProjectile,
    required this.hasExplosion,
    required this.hp,
    required this.speech,
    required this.rebotes,
    required this.ss,
    required this.items,
    required this.wind,
  });

  factory SfxSnapshot.from(GameState state) {
    final enVuelo = state.enVuelo;
    return SfxSnapshot(
      phase: state.phase,
      hasProjectile: state.projectile != null,
      hasExplosion: state.explosion != null,
      hp: [for (final player in state.players) player.hp],
      speech: [for (final player in state.players) player.speechText],
      rebotes: enVuelo.fold(0, (suma, tiro) => suma + tiro.bouncesLeft),
      ss: enVuelo.any((tiro) => tiro.shot == 3),
      items: state.players.fold(
        0,
        (suma, jugador) => suma + jugador.items.fold(0, (a, b) => a + b),
      ),
      wind: state.wind,
    );
  }

  final TurnPhase phase;
  final bool hasProjectile;
  final bool hasExplosion;
  final List<double> hp;
  final List<String?> speech;
  final int rebotes;
  final bool ss;
  final int items;
  final double wind;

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
      if (next.rebotes < prev.rebotes) SfxKind.bounce,
      if (!prev.ss && next.ss) SfxKind.ss,
      if (next.items < prev.items) SfxKind.item,
      if ((next.wind - prev.wind).abs() > 0.01) SfxKind.wind,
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
