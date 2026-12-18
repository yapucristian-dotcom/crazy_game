import '../../config/game_config.dart';
import 'player_state.dart';

/// Un disparo de un mobile. Los números son el primer balance, no definitivos.
class TiroDef {
  const TiroDef({
    required this.nombre,
    required this.dano,
    required this.radio,
    this.proyectiles = 1,
    this.factorViento = 1,
    this.gravedad = 1,
    this.rebotes = 0,
    this.perfora = 0,
    this.seAbreEnTick = 0,
    this.inmoviliza = false,
    this.rayo = false,
    this.rayos = 0,
  });

  final String nombre;
  final double dano;
  final double radio;
  final int proyectiles;
  final double factorViento;
  final double gravedad;
  final int rebotes;
  final double perfora;
  final int seAbreEnTick;
  final bool inmoviliza;
  final bool rayo;

  /// Rayos verticales del Michi-Sat al caer el marcador. 0 = explosión normal.
  final int rayos;
}

class RangoAngulo {
  const RangoAngulo(this.min, this.max);

  final double min;
  final double max;
}

/// Stats de 1 a 5: ataque, defensa, movilidad, dificultad.
class MobileDef {
  const MobileDef({
    required this.id,
    required this.nombre,
    required this.piloto,
    required this.angulo,
    required this.stats,
    required this.tiros,
    required this.descripcion,
  });

  final String id;
  final String nombre;
  final String piloto;
  final RangoAngulo angulo;
  final List<int> stats;
  final List<TiroDef> tiros;
  final String descripcion;

  TiroDef tiro(int indice) {
    final i = indice.clamp(1, 3);
    return tiros[i - 1];
  }
}

/// Tabla de mobiles y tiros. El SS pide [GameConfig.ssUmbral] de daño hecho o
/// recibido, salvo que la sala deje `ssSiempre` en true.
class CatalogoMobiles {
  CatalogoMobiles._();

  static const ids = [
    'ovillotanque',
    'pezcohete',
    'cajapulta',
    'michilaser',
    'gatelite',
  ];

  static const ovillotanque = MobileDef(
    id: 'ovillotanque',
    nombre: 'Ovillotanque',
    piloto: 'Naranjo',
    descripcion: 'Tanque de ovillos. Lento, estable y con un cráter enorme.',
    angulo: RangoAngulo(20, 60),
    stats: [3, 4, 3, 1],
    tiros: [
      TiroDef(nombre: 'Ovillo', dano: 150, radio: 42),
      TiroDef(nombre: 'Ovillo Rebotón', dano: 110, radio: 36, rebotes: 2),
      TiroDef(nombre: 'Madeja Gigante', dano: 450, radio: 78),
    ],
  );

  static const pezcohete = MobileDef(
    id: 'pezcohete',
    nombre: 'Pezcohete',
    piloto: 'Capitán Bigotes',
    descripcion: 'Lanzacohetes de pescado. La sardina casi ignora el viento.',
    angulo: RangoAngulo(25, 70),
    stats: [4, 2, 3, 2],
    tiros: [
      TiroDef(nombre: 'Sardina', dano: 140, radio: 34, factorViento: 0.25),
      TiroDef(
        nombre: 'Cardumen',
        dano: 70,
        radio: 28,
        proyectiles: 3,
        seAbreEnTick: 18,
      ),
      TiroDef(nombre: 'Atún Torpedo', dano: 420, radio: 40, perfora: 36),
    ],
  );

  static const cajapulta = MobileDef(
    id: 'cajapulta',
    nombre: 'Cajapulta',
    piloto: 'Sombra',
    descripcion: 'Catapulta de cartón. Tira alto y puede clavar al rival.',
    angulo: RangoAngulo(30, 80),
    stats: [3, 3, 2, 3],
    tiros: [
      TiroDef(nombre: 'Lata de Atún', dano: 160, radio: 40, gravedad: 1.45),
      TiroDef(
        nombre: 'Caja Sorpresa',
        dano: 65,
        radio: 30,
        proyectiles: 3,
        seAbreEnTick: 12,
      ),
      TiroDef(
        nombre: 'Bomba de Arena',
        dano: 380,
        radio: 48,
        inmoviliza: true,
      ),
    ],
  );

  static const michilaser = MobileDef(
    id: 'michilaser',
    nombre: 'Michiláser',
    piloto: 'Nieve',
    descripcion: 'Mecha con puntero. El punto rojo no siente el viento.',
    angulo: RangoAngulo(0, 45),
    stats: [5, 2, 4, 4],
    tiros: [
      TiroDef(nombre: 'Punto Rojo', dano: 130, radio: 30, factorViento: 0),
      TiroDef(
        nombre: 'Doble Destello',
        dano: 80,
        radio: 28,
        proyectiles: 2,
        seAbreEnTick: 1,
      ),
      TiroDef(
        nombre: 'Rayo Ronroneo',
        dano: 400,
        radio: 22,
        rayo: true,
        factorViento: 0,
        perfora: 520,
      ),
    ],
  );

  static const gatelite = MobileDef(
    id: 'gatelite',
    nombre: 'Gatélite',
    piloto: 'Órbita',
    descripcion: 'Platillo con satélite. El cascabel marca el punto y el Michi-Sat deja caer rayos.',
    angulo: RangoAngulo(20, 75),
    stats: [4, 2, 4, 4],
    tiros: [
      TiroDef(nombre: 'Cascabel Guía', dano: 150, radio: 34, rayos: 1),
      TiroDef(nombre: 'Doble Miaucascabel', dano: 60, radio: 26, rayos: 3),
      TiroDef(nombre: 'Cascabel Real', dano: 420, radio: 46, rayos: 5),
    ],
  );

  static const todos = [ovillotanque, pezcohete, cajapulta, michilaser, gatelite];

  static const items = [
    'Disparo doble',
    'Teletransporte',
    'Curar',
    'Bloqueo de viento',
    'Escudo',
    'Fuerza+',
  ];

  static MobileDef de(String? id) {
    for (final mobile in todos) {
      if (mobile.id == id) {
        return mobile;
      }
    }
    return ovillotanque;
  }

  /// Grados del cañón respecto al horizonte. 45° es siempre la misma
  /// dirección en el mapa, en llano o en una cuesta.
  static double anguloUniversal(PlayerState jugador) {
    final grados = GameConfig.radToDeg(jugador.angleRad);
    return jugador.facing >= 0 ? grados : 180 - grados;
  }

  /// Recorrido del cañón sobre el cuerpo. Sirve para no salir del arco
  /// del mobile cuando el suelo se inclina.
  static double anguloRelativo(PlayerState jugador) {
    final grados = GameConfig.radToDeg(jugador.angleRad);
    final suelo = GameConfig.radToDeg(jugador.pendiente);
    return jugador.facing >= 0 ? grados + suelo : 180 - grados - suelo;
  }

  static void fijarAnguloRelativo(PlayerState jugador, double relativo) {
    final rango = de(jugador.mobile).angulo;
    final clamped = relativo.clamp(rango.min, rango.max);
    final suelo = GameConfig.radToDeg(jugador.pendiente);
    final mundo = jugador.facing >= 0 ? clamped - suelo : 180 - clamped - suelo;
    jugador.angleRad = GameConfig.degToRad(mundo);
  }
}
