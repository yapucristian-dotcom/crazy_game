import 'package:flame_audio/flame_audio.dart';

import '../assets/game_assets.dart';
import 'audio_settings.dart';

/// Música de fondo en bucle. Un solo player, fuera del ciclo de red.
class BgmController {
  BgmController({
    AudioSettings? settings,
  }) : settings = settings ?? AudioSettings.instance;

  final AudioSettings settings;

  static const double volume = 0.12;
  static const double duckedVolume = 0.04;
  static bool _ducked = false;

  static bool _warm = false;
  static Future<void>? _warming;

  bool _listening = false;
  bool _started = false;
  bool _attached = false;

  /// Decodifica el MP3. Llamar en lobby o menú, no en el loop de 50 ms.
  static Future<void> warmUp() {
    return _warming ??= _warmUp();
  }

  static Future<void> _warmUp() async {
    try {
      await FlameAudio.bgm.initialize();
      for (final prefix in [GameAssets.audioPrefix, 'assets/audio/']) {
        try {
          FlameAudio.audioCache.prefix = prefix;
          await FlameAudio.audioCache.load(GameAssets.bgm);
          _warm = true;
          return;
        } catch (_) {}
      }
    } catch (_) {}
    _warming = null;
  }

  Future<void> attach() async {
    if (_attached) {
      return;
    }
    _attached = true;
    if (!_listening) {
      settings.addListener(_onSettings);
      _listening = true;
    }
    await warmUp();
    if (!_attached) {
      return;
    }
    await _sync();
  }

  Future<void> detach() async {
    if (_listening) {
      settings.removeListener(_onSettings);
      _listening = false;
    }
    _attached = false;
    _started = false;
    _ducked = false;
    try {
      await FlameAudio.bgm.stop();
    } catch (_) {}
  }

  /// Baja la música mientras suena una nota de voz.
  static Future<void> duck() async {
    _ducked = true;
    try {
      await FlameAudio.bgm.audioPlayer.setVolume(duckedVolume);
    } catch (_) {}
  }

  static Future<void> unduck() async {
    _ducked = false;
    try {
      await FlameAudio.bgm.audioPlayer.setVolume(volume);
    } catch (_) {}
  }

  void _onSettings() {
    _sync();
  }

  Future<void> _sync() async {
    if (!_attached || !_warm) {
      return;
    }
    try {
      if (settings.muted) {
        if (_started) {
          await FlameAudio.bgm.pause();
        }
        return;
      }
      if (_started) {
        await FlameAudio.bgm.resume();
        return;
      }
      await FlameAudio.bgm.play(
        GameAssets.bgm,
        volume: _ducked ? duckedVolume : volume,
      );
      _started = true;
    } catch (_) {}
  }
}
