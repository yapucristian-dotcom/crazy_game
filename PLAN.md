# Crazy — Plan del proyecto

Minijuego 2D por turnos en Flutter, inspirado en la mecánica del antiguo Crazy de Motorola (similar a Worms, en versión sencilla).

Los gráficos serán propios. No se copiarán assets ni arte original de Motorola.

---

## Objetivo

Un juego local para dos jugadores en el mismo celular:

Jugador 1 apunta → dispara → proyectil → explosión → daño → turno del Jugador 2 → repetir.

Prioridad:

**Jugabilidad > arquitectura simple > rendimiento > gráficos**

---

## Fuera de alcance (no se implementa ahora)

- Multijugador online
- Login / registro
- Servidor / base de datos
- Ranking
- Monedas, tienda, skins, inventario
- Mejoras de personajes / niveles
- Matchmaking / chat
- Publicidad / compras in-app
- Armas múltiples
- Joystick avanzado
- Sonidos y animaciones complejas (van en MVP 2)
- IA

Eso podrá añadirse después, cuando el juego se integre en una red social.

---

## Tecnología

| Decisión | Elección |
|---|---|
| App / HUD / menús | Flutter + Dart |
| Mundo 2D (sprites, cámara, loop) | Flame (`GameWidget`) |
| Física | Cinemática propia (sin Box2D / Forge2D) |
| Terreno | Máscara de celdas (`Uint8List`) + imagen cacheada |
| Estado y turnos | Dart puro, separado del render |
| Plataforma objetivo | Android (móvil) |

**Paquete del MVP 1:** solo `flame` (^1.38.2).

No se usarán `flame_forge2d`, `flame_tiled`, `flame_audio` ni librerías de red.

El juego se embebe como widget. Luego podrá vivir dentro de una app social Flutter sin reescribir el motor.

---

## Arquitectura

Tres capas que no se mezclan:

```
Flutter (pantallas, HUD, botones)
        ↓  envía GameEvent
GameSession (aplica eventos, dueño del estado)
        ↓  muta
GameState + sistemas (Dart puro, sin Flame ni widgets)
        ↑  se pinta
Flame (sprites, terreno, proyectil, explosión)
```

- Los sistemas no importan Flame ni widgets.
- Los componentes Flame solo pintan y leen estado.
- Ningún componente de juego habla con red.

### Estructura de carpetas

```
lib/
├── main.dart
├── app.dart
│
├── game/
│   ├── crazy_game.dart
│   ├── config/
│   │   └── game_config.dart
│   │
│   ├── core/
│   │   ├── models/
│   │   │   ├── game_state.dart
│   │   │   ├── player_state.dart
│   │   │   ├── projectile_state.dart
│   │   │   ├── terrain_mask.dart
│   │   │   └── turn_phase.dart
│   │   ├── events/
│   │   │   └── game_event.dart
│   │   ├── systems/
│   │   │   ├── turn_system.dart
│   │   │   ├── physics_system.dart
│   │   │   ├── collision_system.dart
│   │   │   ├── damage_system.dart
│   │   │   └── terrain_system.dart
│   │   └── session/
│   │       ├── game_session.dart
│   │       └── local_game_session.dart
│   │
│   └── components/
│       ├── player_component.dart
│       ├── projectile_component.dart
│       ├── terrain_component.dart
│       └── explosion_component.dart
│
├── screens/
│   ├── main_menu_screen.dart
│   └── game_screen.dart
│
└── widgets/
    ├── game_hud.dart
    ├── game_controls.dart
    └── game_over_banner.dart
```

---

## Mecánica del MVP 1

### Jugadores

- Dos personajes, lados opuestos del escenario.
- Sprite 2D provisional (formas simples, colores rojo / azul).
- 100 HP.
- Posición, dirección, ángulo de disparo.
- Movimiento izquierda / derecha en su turno.

### Turnos

En el turno activo se puede **mover y apuntar a la vez**. Al disparar, el input se bloquea hasta resolver el tiro.

```
idleTurn          → mover + apuntar + disparar
projectileFlight  → el proyectil vuela
explosion         → recorte de terreno
aftermath         → daño y caída de personajes
checkWinner
  → gameOver      (alguien llegó a 0 HP)
  → idleTurn      (cambia de jugador)
```

### Física del disparo

- Una sola arma.
- Potencia constante.
- Ángulo variable.
- Gravedad.
- Trayectoria parabólica.
- Colisión con terreno y con jugadores.
- Reloj fijo a 60 ticks/s (para que luego la simulación pueda ser determinista).

### Terreno destructible

- Un solo escenario horizontal, tamaño lógico **640 × 360**.
- Máscara de ocupación: 1 celda = 1 píxel del mundo.
- La explosión recorta un círculo de celdas (las pasa a “aire”).
- La textura se regenera solo cuando hay explosión.
- Si se destruye el piso bajo un jugador, cae.
- Caer fuera del mapa = 0 HP.

### Cámara e interfaz

- Mundo fijo; Flame lo escala al tamaño del celular.
- HUD y controles en widgets Flutter (`SafeArea`), encima del `GameWidget`.
- Estética retro 2D / pixel art, colores claros, interfaz simple.

### Controles táctiles

- Botón izquierda
- Botón derecha
- Control de ángulo
- Botón DISPARAR

### HUD

- Jugador en turno
- Vida de ambos (❤️ 100)
- Ángulo (opcional, si cabe sin recargar la UI)
- Botón disparar

### Victoria

Al llegar un jugador a 0 HP:

- Mensaje: **¡JUGADOR 1 GANA!** / **¡JUGADOR 2 GANA!**
- Botón: **JUGAR NUEVAMENTE**

---

## Preparación para futuro online (sin implementarlo)

Todo el juego habla por eventos:

```
GameEvent → GameSession.apply(event) → GameState
```

Eventos del MVP:

- `StartMatch`
- `Move(playerId, dirección)`
- `AdjustAngle(playerId, delta)`
- `Fire(playerId)`
- `Tick`

Hoy: `LocalGameSession` (mismo dispositivo).

Después: el servidor (Laravel) podría correr los mismos sistemas; el cliente solo pintaría el estado. El terreno se sincronizaría enviando explosiones `(x, y, radio)`, no el bitmap entero.

---

## Fases

### MVP 1 — jugable local (esta etapa)

- [x] Abrir el juego
- [x] Mostrar escenario
- [x] Mostrar dos personajes
- [x] Mostrar turno
- [x] Mover personaje
- [x] Apuntar
- [x] Disparar
- [x] Proyectil con gravedad
- [x] Colisión
- [x] Explosión
- [x] Destrucción del terreno
- [x] Daño
- [x] Cambiar turno
- [x] Detectar ganador
- [x] Reiniciar partida

### MVP 2 — pulido (después)

Detalle y orden de pasos: [PLAN_MVP2.md](PLAN_MVP2.md)

- Modo vertical cómodo
- Gato azul (hombre) y gata rosa (mujer)
- Globo de texto en el turno
- Sprites propios, animaciones, sonidos
- HUD y menú más completos

### Versión online (después)

- Salas y matchmaking
- WebSockets
- Sincronización de Game State
- Jugador remoto / reconexión
- Integración con la red social

---

## Orden de implementación del MVP 1

Se construye por pasos. No se genera el juego entero de una vez.

1. [x] Añadir Flame, quitar la plantilla del contador, menú mínimo y pantalla de juego vacía.
2. [x] `GameConfig` + modelos + `LocalGameSession`.
3. [x] Terreno: máscara + colina simple + dibujo cacheado.
4. [x] Dos jugadores colocados y de pie sobre el suelo.
5. [x] HUD de turno y vida.
6. [x] Movimiento ← →.
7. [x] Ángulo + disparo + parábola.
8. [x] Colisión + explosión + recorte circular.
9. [x] Daño + cambio de turno.
10. [x] Game over + reiniciar.

Cada paso debe quedar visible o jugable antes de pasar al siguiente.

---

## Estilo visual (MVP 1)

- 2D, sensación de Java de celular de los 2000.
- Personajes pequeños (placeholders geométricos).
- Escenario sencillo (cielo claro, nubes simples, tierra).
- Interfaz mínima.
- Escalado nearest-neighbor (píxeles nítidos).

Los sprites definitivos y el pixel art propio entran en el MVP 2.
