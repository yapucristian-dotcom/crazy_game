import 'package:flutter/foundation.dart';

/// Mute compartido entre menú y partida. No toca reglas de juego.
class AudioSettings extends ChangeNotifier {
  AudioSettings._();

  static final AudioSettings instance = AudioSettings._();

  bool muted = false;

  void toggle() {
    muted = !muted;
    notifyListeners();
  }
}
