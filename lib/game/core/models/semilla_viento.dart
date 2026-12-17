/// Viento determinista. La misma semilla y el mismo número de turno
/// dan el mismo valor en cualquier teléfono. No usa [Random] de dart:math.
class SemillaViento {
  SemillaViento._();

  static int mulberry32(int semilla) {
    var t = _u32(semilla + 0x6D2B79F5);
    t = _u32(_u32(t ^ (t >> 15)) * (t | 1));
    t = _u32(_u32(t ^ (t >> 7)) * (t | 61));
    return _u32(t ^ (t >> 14));
  }

  /// Aceleración horizontal en píxeles/segundo², entre -20 y 20.
  static double aceleracion(int semilla, int turno) {
    final mezcla = _u32(semilla ^ _u32(turno * 0x9E3779B9));
    final n = mulberry32(mezcla == 0 ? 1 : mezcla);
    final unidad = (n & 0xFFFF) / 65535;
    return unidad * 40 - 20;
  }

  static int _u32(int n) => n & 0xFFFFFFFF;
}
