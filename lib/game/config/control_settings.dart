import 'package:flutter/foundation.dart';

import '../core/models/fire_power.dart';

/// Preferencias de controles compartidas entre pantallas. Igual que
/// [AudioSettings], viven mientras la app esté abierta y no tocan reglas.
class ControlSettings extends ChangeNotifier {
  ControlSettings._();

  static final ControlSettings instance = ControlSettings._();

  PowerMode powerMode = PowerMode.levels;

  void setPowerMode(PowerMode mode) {
    if (mode == powerMode) {
      return;
    }
    powerMode = mode;
    notifyListeners();
  }

  void togglePowerMode() {
    setPowerMode(
      powerMode == PowerMode.levels ? PowerMode.bar : PowerMode.levels,
    );
  }
}
