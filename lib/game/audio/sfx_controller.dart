import 'dart:async';

import 'package:flame_audio/flame_audio.dart';

import '../assets/game_assets.dart';
import '../core/session/game_session.dart';
import 'audio_settings.dart';
import 'sfx_cues.dart';

/// Escucha [GameSession] y pinta SFX. No calcula daño ni turnos.
class SfxController {
  SfxController({
    required this.session,
    AudioSettings? settings,
  }) : settings = settings ?? AudioSettings.instance;

  final GameSession session;
  final AudioSettings settings;
  SfxSnapshot? _prev;
  bool _listening = false;

  Future<void> attach() async {
    try {
      FlameAudio.audioCache.prefix = GameAssets.audioPrefix;
      await FlameAudio.audioCache.loadAll(GameAssets.sfxAll);
    } catch (_) {
      // En tests o sin plugin nativo se sigue en silencio.
    }
    _prev = SfxSnapshot.from(session.state);
    if (!_listening) {
      session.addListener(_onSession);
      _listening = true;
    }
  }

  void detach() {
    if (_listening) {
      session.removeListener(_onSession);
      _listening = false;
    }
  }

  void playTap() => _play(GameAssets.sfxTap);

  void _onSession() {
    final next = SfxSnapshot.from(session.state);
    final prev = _prev ?? next;
    _prev = next;
    for (final cue in SfxSnapshot.cues(prev, next)) {
      switch (cue) {
        case SfxKind.shoot:
          _play(GameAssets.sfxShoot);
        case SfxKind.explode:
          _play(GameAssets.sfxExplode);
        case SfxKind.hurt:
          _play(GameAssets.sfxHurt);
        case SfxKind.win:
          _play(GameAssets.sfxWin);
        case SfxKind.say:
          _play(GameAssets.sfxSay);
        case SfxKind.bounce:
          _play(GameAssets.sfxBounce);
        case SfxKind.ss:
          _play(GameAssets.sfxSs);
        case SfxKind.item:
          _play(GameAssets.sfxItem);
        case SfxKind.wind:
          _play(GameAssets.sfxWind);
      }
    }
  }

  void _play(String file) {
    if (settings.muted) {
      return;
    }
    try {
      unawaited(() async {
        final player = await FlameAudio.play(file);
        try {
          await player.onPlayerComplete.first.timeout(
            const Duration(seconds: 3),
          );
        } catch (_) {}
        await player.dispose();
      }());
    } catch (_) {
      // El rebote, el SS, el ítem y el viento pueden no tener archivo todavía.
    }
  }
}
