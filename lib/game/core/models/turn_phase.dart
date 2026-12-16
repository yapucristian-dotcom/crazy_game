/// Fases de un turno. El render no decide transiciones: solo las pinta.
enum TurnPhase {
  /// El jugador activo puede mover, apuntar y disparar.
  idleTurn,

  /// El proyectil está en el aire. Sin input.
  projectileFlight,

  /// Recorte del terreno y efecto breve de explosión.
  explosion,

  /// Aplicar daño y dejar caer a los personajes si no hay piso.
  aftermath,

  /// ¿Alguien llegó a 0 HP?
  checkWinner,

  gameOver,
}
