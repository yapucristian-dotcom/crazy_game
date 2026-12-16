import '../events/game_event.dart';
import '../models/game_state.dart';

/// Contrato de una partida. Hoy es local; mañana puede ser remota.
abstract interface class GameSession {
  GameState get state;

  void apply(GameEvent event);

  /// Igual que [apply], pero el evento viene de otro cliente y no debe
  /// reenviarse a la red (el anfitrion lo simula y ya).
  void applyRemote(GameEvent event);

  void addListener(void Function() listener);

  void removeListener(void Function() listener);
}
