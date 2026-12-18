import 'dart:math' as math;

/// Constantes del juego. Sin Flame ni widgets: los sistemas y la sesión
/// leen de aquí para que la simulación sea la misma en local y, más adelante,
/// en un servidor.
class GameConfig {
  GameConfig._();

  /// Lo que se ve en pantalla. El mapa puede ser más grande.
  static const int viewWidth = 640;
  static const int viewHeight = 360;

  static const double minZoom = 0.6;
  static const double maxZoom = 2.4;

  /// Mapa lógico. Cabe 4 vs 4; en local sigue siendo 1 vs 1.
  static const int worldWidth = 1280;
  static const int worldHeight = 360;

  /// Simulación a 60 ticks por segundo (reloj fijo).
  static const int ticksPerSecond = 60;
  static const double tickDt = 1 / ticksPerSecond;

  /// Píxeles / segundo². Se afinará cuando el disparo esté jugable.
  static const double gravity = 420;

  /// Vida de un mobile. Los daños de la tabla están pensados para este techo.
  static const double maxHp = 1000;

  static const double playerRadius = 10;
  static const double playerWidth = 24;
  static const double playerMoveSpeed = 120;

  /// Caminata máxima por turno: 3 anchos del gato.
  static const double walkBudgetPerTurn = playerWidth * 3;
  static const double spawnMinSeparation = 96;

  /// Ventana para buscar el suelo bajo los pies, sin saltar a un techo lejano.
  static const double maxClimbPx = 6;

  /// Cuánto puede subir o bajar el cuerpo en un paso. La ladera del cañón
  /// sube unos 16 px en un paso de 2; una pared o una isla siguen bloqueando.
  static const double maxStepPx = 22;

  static const double minAngleDeg = 5;
  static const double maxAngleDeg = 175;
  static const double angleStepDeg = 3;
  static const double angleSpeedDegPerSecond = 70;
  static const double defaultAimAngleDeg = 45;

  /// Velocidad inicial media del proyectil, en píxeles / segundo.
  static const double firePower = 400;

  /// Cuánto tarda la barra de potencia en llenarse manteniendo DISPARAR.
  /// Al llegar al tope dispara sola, como en GunBound.
  static const double powerChargeSeconds = 1.8;
  static const double barrelLength = 18;
  static const double projectileRadius = 3.5;
  static const int projectileSubsteps = 3;

  /// Tope de un proyectil, en subpasos. Si para entonces no tocó nada, el tiro
  /// se da por fallado y el turno sigue. 8 s de vuelo bastan para cualquier parábola.
  static const int maxProjectileSubsteps =
      ticksPerSecond * projectileSubsteps * 8;

  static const double explosionRadius = 32;
  static const double explosionDuration = 0.4;

  /// Aviso, caída, impacto y restos del Michi-Sat.
  static const double rayoSatDuracion = 0.78;
  static const double aftermathDuration = 0.3;
  static const double maxExplosionDamage = 50;

  /// Distancia mínima para que el disparo pueda golpear a quien lo lanzó.
  static const double projectileOwnerSafeDistance = 22;

  /// Altura de la superficie en los bordes de la colina (Y crece hacia abajo).
  static const int hillBaseY = 250;

  /// Cuánto más alta es la cima (centro) respecto a los bordes, en píxeles.
  static const int hillAmplitude = 95;

  /// Cimas izquierda / derecha de la isla (hueco para más gatos después).
  static const double player1StartX = 220;
  static const double player2StartX = 1060;

  static const int maxSpeechChars = 36;
  static const int speechDurationTicks = ticksPerSecond * 4;
  static const String speechAudioMark = '♪';
  static const int maxSpeechAudioSeconds = 7;

  /// Si no disparas en este plazo, el turno pasa solo.
  static const int turnDurationSeconds = 50;

  /// false: el turno rota en orden. true: dispara quien menos demora lleva.
  static const bool turnosPorDemora = false;

  /// Daño hecho o recibido para poder elegir el SS. Si [ssSiempre] es true, no aplica.
  static const double ssUmbral = 400;

  /// false: el SS espera la carga. true: se puede usar desde el primer turno.
  static const bool ssSiempre = false;
  static const int turnDurationTicks = ticksPerSecond * turnDurationSeconds;

  /// El historial de la esquina dura mas que la nubecita, para quien iba
  /// mirando la parabola.
  static const int chatLogDurationSeconds = 16;
  static const int chatLogDurationTicks = ticksPerSecond * chatLogDurationSeconds;
  static const int maxChatLines = 5;

  static String sanitizeSpeech(String raw) {
    final flat = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (flat.isEmpty) {
      return '';
    }
    return flat.length <= maxSpeechChars
        ? flat
        : flat.substring(0, maxSpeechChars);
  }

  static double degToRad(double degrees) => degrees * math.pi / 180;

  static double radToDeg(double radians) => radians * 180 / math.pi;

  /// Recorta decimales antes de mandar el estado por la red. Un double suelto
  /// ocupa hasta 18 caracteres en JSON y el estado se manda diez veces por
  /// segundo; a esta escala la diferencia no se ve en pantalla.
  static double netRound(double value, {int places = 1}) {
    final factor = math.pow(10, places);

    return (value * factor).roundToDouble() / factor;
  }
}
