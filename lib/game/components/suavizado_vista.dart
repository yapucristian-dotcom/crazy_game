import 'dart:math' as math;

/// Recorre la pintura del invitado entre una foto y la siguiente.
///
/// El estado sigue siendo el del anfitrión. Esto solo mueve lo que se ve,
/// para que un salto de 50 ms no se note como un tirón.
class SuavizadoVista {
  /// Un cambio mayor es un teletransporte o una caída: se pinta de golpe.
  static const double saltoPx = 48;

  /// El gato propio se acerca si el anfitrión va solo un poco por detrás.
  static const double ajustePropioPx = 12;

  static const double fotoSegundos = 0.05;
  static const double ajusteSegundos = 0.10;

  double x = 0;
  double y = 0;
  double _desdeX = 0;
  double _desdeY = 0;
  double _haciaX = 0;
  double _haciaY = 0;
  double _edad = 1;
  double _extra = 0;
  bool _listo = false;

  /// [alInstante] pega la pintura al estado: el anfitrión, o el invitado
  /// mientras predice su propio paso. [propio] alarga el ajuste corto.
  void seguir(
    double metaX,
    double metaY,
    double dt, {
    required bool propio,
    required bool alInstante,
  }) {
    final dx = metaX - x;
    final dy = metaY - y;
    final dist = _listo ? math.sqrt(dx * dx + dy * dy) : 0.0;
    final salto = !_listo ||
        alInstante ||
        dist > saltoPx ||
        (propio && dist > ajustePropioPx);
    if (salto) {
      _colocar(metaX, metaY);
      return;
    }
    final misma =
        (metaX - _haciaX).abs() < 0.35 && (metaY - _haciaY).abs() < 0.35;
    if (!misma) {
      _desdeX = x;
      _desdeY = y;
      _haciaX = metaX;
      _haciaY = metaY;
      _edad = 0;
      _extra = 0;
    }
    final duracion = propio ? ajusteSegundos : fotoSegundos;
    if (duracion <= 0) {
      _colocar(metaX, metaY);
      return;
    }
    _edad = (_edad + dt / duracion).clamp(0.0, 1.0);
    x = _desdeX + (_haciaX - _desdeX) * _edad;
    y = _desdeY + (_haciaY - _desdeY) * _edad;
  }

  /// Adelanta la pintura con la velocidad del último snapshot, como mucho
  /// un intervalo de foto, para no quedarse siempre medio paso atrás.
  void adelantar(double vx, double vy, double dt) {
    if (!_listo) {
      return;
    }
    _extra = (_extra + dt).clamp(0.0, fotoSegundos);
    x = _haciaX + vx * _extra;
    y = _haciaY + vy * _extra;
  }

  void _colocar(double metaX, double metaY) {
    _listo = true;
    x = metaX;
    y = metaY;
    _desdeX = metaX;
    _desdeY = metaY;
    _haciaX = metaX;
    _haciaY = metaY;
    _edad = 1;
    _extra = 0;
  }
}
