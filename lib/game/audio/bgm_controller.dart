import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/widgets.dart';

import '../assets/game_assets.dart';
import 'audio_settings.dart';

/// Música de fondo en bucle. Player propio: el de Flame reanuda el bucle
/// al volver a primer plano aunque la partida ya haya terminado.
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
  static AudioPlayer? _reproductor;
  static Future<void>? _soltando;
  static bool _observando = false;
  static final _ciclo = _CicloVidaBgm();

  /// Cada salida de la partida invalida un play() que todavía no terminó.
  static int _epoca = 0;

  /// false = en la sala no hay música, aunque un resume atrasado llegue después.
  static bool _quiereSonar = false;

  bool _listening = false;
  bool _started = false;
  bool _attached = false;
  int _epocaLocal = 0;

  /// Decodifica el MP3. Llamar en lobby o menú, no en el loop de 50 ms.
  static Future<void> warmUp() {
    return _warming ??= _warmUp();
  }

  static Future<void> _warmUp() async {
    try {
      await _asegurarPlayer();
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

  static Future<AudioPlayer> _asegurarPlayer() async {
    final existente = _reproductor;
    if (existente != null) {
      return existente;
    }
    final player = AudioPlayer();
    await player.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
    _reproductor = player;
    if (!_observando) {
      WidgetsBinding.instance.addObserver(_ciclo);
      _observando = true;
    }
    return player;
  }

  Future<void> attach() async {
    if (_attached) {
      return;
    }
    _attached = true;
    _epocaLocal = ++_epoca;
    _quiereSonar = true;
    if (!_listening) {
      settings.addListener(_onSettings);
      _listening = true;
    }
    await warmUp();
    if (!_attached || _epocaLocal != _epoca || !_quiereSonar) {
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
    if (_epocaLocal == _epoca) {
      await callar();
    }
  }

  /// Corta el bucle aunque un play() atrasado termine después de salir.
  static Future<void> callar() async {
    _quiereSonar = false;
    _ducked = false;
    final epoca = ++_epoca;
    await _soltar();
    // En Android el resume nativo puede terminar después del stop y el
    // bucle vuelve a sonar ya en la sala. Se vuelve a cortar un momento.
    for (final ms in const [80, 250, 700]) {
      unawaited(
        Future<void>.delayed(Duration(milliseconds: ms), () async {
          if (!_quiereSonar && _epoca == epoca) {
            await _soltar();
          }
        }),
      );
    }
  }

  /// Un stop nativo que no vuelve no puede dejar al jugador dentro de la
  /// partida. Tras varias rondas el player de Android a veces se queda
  /// esperando el release.
  static const _topeAudio = Duration(milliseconds: 400);

  static Future<void> _conTope(Future<void> Function() accion) async {
    try {
      await accion().timeout(_topeAudio);
    } catch (_) {}
  }

  static Future<void> _soltar() {
    // Varias salidas seguidas no pueden apilar stops nativos: cada uno
    // espera su plazo y, tras tres partidas, el teléfono entero se arrastra.
    return _soltando ??= _soltarDeVerdad().whenComplete(() {
      _soltando = null;
    });
  }

  static Future<void> _soltarDeVerdad() async {
    // Por si una partida anterior dejó el player de Flame en bucle.
    try {
      FlameAudio.bgm.isPlaying = false;
    } catch (_) {}
    await _conTope(() => FlameAudio.bgm.stop());
    final player = _reproductor;
    if (player == null) {
      return;
    }
    await _conTope(() => player.setVolume(0));
    await _conTope(() => player.pause());
    await _conTope(() => player.setReleaseMode(ReleaseMode.stop));
    await _conTope(() => player.stop());
  }

  /// Baja la música mientras suena una nota de voz.
  static Future<void> duck() async {
    _ducked = true;
    if (!_quiereSonar) {
      return;
    }
    try {
      await _reproductor?.setVolume(duckedVolume);
    } catch (_) {}
  }

  static Future<void> unduck() async {
    _ducked = false;
    if (!_quiereSonar) {
      return;
    }
    try {
      await _reproductor?.setVolume(volume);
    } catch (_) {}
  }

  void _onSettings() {
    _sync();
  }

  Future<void> _sync() async {
    final epoca = _epocaLocal;
    if (!_attached || !_warm || epoca != _epoca || !_quiereSonar) {
      return;
    }
    try {
      final player = await _asegurarPlayer();
      if (settings.muted) {
        if (_started) {
          await player.pause();
        }
        return;
      }
      if (_started) {
        await player.setVolume(_ducked ? duckedVolume : volume);
        await player.resume();
        if (!_quiereSonar || epoca != _epoca || !_attached) {
          _started = false;
          await _soltar();
        }
        return;
      }
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(_ducked ? duckedVolume : volume);
      var fuenteLista = false;
      for (final prefix in [GameAssets.audioPrefix, 'assets/audio/']) {
        try {
          player.audioCache = AudioCache(prefix: prefix);
          await player.setSource(AssetSource(GameAssets.bgm));
          fuenteLista = true;
          break;
        } catch (_) {}
      }
      if (!fuenteLista) {
        return;
      }
      if (!_quiereSonar || epoca != _epoca || !_attached) {
        await _soltar();
        return;
      }
      await player.resume();
      if (!_quiereSonar || epoca != _epoca || !_attached) {
        _started = false;
        await _soltar();
        return;
      }
      _started = true;
    } catch (_) {}
  }
}

class _CicloVidaBgm extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final player = BgmController._reproductor;
    if (player == null) {
      return;
    }
    if (!BgmController._quiereSonar) {
      player.stop();
      return;
    }
    if (state == AppLifecycleState.resumed) {
      if (!AudioSettings.instance.muted) {
        player.resume();
      }
    } else {
      player.pause();
    }
  }
}
