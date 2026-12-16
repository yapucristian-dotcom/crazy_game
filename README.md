# crazy_game

Motor de CrazyCat, el minijuego 2D por turnos de MIWI. Está hecho con Flutter y Flame. `miwichat_flutter` lo usa como paquete para la partida local, el audio y los ajustes de juego. La red de las salas vive en la app, no aquí.

## Probarlo solo

```bash
flutter pub get
flutter run
```

## Usarlo desde miwichat_flutter

```yaml
dependencies:
  crazy_game:
    git:
      url: https://github.com/yapucristian-dotcom/crazy_game.git
      ref: main
```

La app importa el paquete por `package:crazy_game/crazy_game.dart`.
