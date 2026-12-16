/// Fuerza del disparo por niveles. La elige el jugador en su turno con un
/// toque; es la forma rápida. La alternativa es la barra continua
/// ([PowerMode.bar]), que da cualquier valor entre [minSpeed] y [maxSpeed].
enum FirePower {
  light(260),
  medium(400),
  strong(530);

  const FirePower(this.speed);

  /// Píxeles / segundo al salir del cañón.
  final double speed;

  /// Extremos de la barra continua. Los tres niveles caen dentro del rango
  /// (LEVE ≈ 17 %, MEDIO ≈ 56 %, FUERTE ≈ 92 %), así que un jugador con barra
  /// puede imitar a uno con niveles y viceversa.
  static const double minSpeed = 200;
  static const double maxSpeed = 560;

  /// Velocidad para una fracción 0..1 de la barra.
  static double speedFor(double fraction) {
    final f = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
    return minSpeed + (maxSpeed - minSpeed) * f;
  }

  /// Equivalente en barra de este nivel, para pintar el medidor al cambiar
  /// de modo sin perder la fuerza que ya tenía el jugador.
  double get asFraction {
    final span = maxSpeed - minSpeed;
    if (span <= 0) {
      return 0;
    }
    return ((speed - minSpeed) / span).clamp(0.0, 1.0);
  }

  /// Nivel cuyo color corresponde a esta fracción de barra (para pintar).
  static FirePower bandFor(double fraction) {
    if (fraction < 0.34) {
      return FirePower.light;
    }
    if (fraction < 0.67) {
      return FirePower.medium;
    }
    return FirePower.strong;
  }

  FirePower get next => switch (this) {
        FirePower.light => FirePower.medium,
        FirePower.medium => FirePower.strong,
        FirePower.strong => FirePower.light,
      };

  String get label => switch (this) {
        FirePower.light => 'LEVE',
        FirePower.medium => 'MEDIO',
        FirePower.strong => 'FUERTE',
      };
}

/// Cómo elige el jugador la potencia en su pantalla. Es una preferencia de
/// controles, no una regla: los dos modos producen el mismo tipo de disparo.
enum PowerMode {
  /// Tres niveles (LEVE / MEDIO / FUERTE) con un toque.
  levels,

  /// Barra que se carga mientras se mantiene DISPARAR y suelta al soltar,
  /// como en GunBound.
  bar;

  String get label => switch (this) {
        PowerMode.levels => 'NIVELES',
        PowerMode.bar => 'BARRA',
      };
}
