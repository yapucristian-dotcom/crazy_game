# Crazy — Plan del MVP 2 (pulido)

El MVP 1 ya es jugable en local: mover, apuntar, disparar, cráter, daño, turnos y victoria. Está pensado en **horizontal**.

El MVP 2 no cambia la mecánica de fondo (parábola, cráter, daño, turnos). Lo deja con cara de minijuego Java de celular, **cómodo en vertical**, con **gatos pixel** propios y un **globo de texto** en el turno.

Prioridad (igual que antes):

**Jugabilidad > arquitectura simple > rendimiento > gráficos**

Documento hermano: [PLAN.md](PLAN.md) (arquitectura y MVP 1).

---

## Objetivo

Que una partida se sienta completa al jugarla en Android, sobre todo **sujetando el celular en vertical**:

- Escenario y controles cómodos en portrait (pulgares abajo).
- Personajes: gato pixel **azul = hombre**, gato pixel **rosa = mujer**.
- En tu turno puedes escribir un texto corto y se ve en una nubecita sobre tu gato (como si hablara).
- Feedback al caminar, disparar y explotar.
- Menú y HUD más claros.
- Sin tocar red, tienda ni nuevas reglas pesadas.

---

## Fuera de alcance (MVP 2)

Sigue sin implementarse:

- Multijugador online / WebSockets / Laravel
- Chat persistente, historial o sala de chat
- Login, ranking, monedas, tienda, skins
- Armas múltiples
- Barra de potencia (el disparo sigue con potencia fija)
- Joystick
- IA
- Viento
- Mapas extra o scroll de mundo grande
- Publicidad / compras

El texto del globo es **local, de una frase, en el turno**. El día de mañana el mismo evento (`Say`) se podrá mandar por red. No es un chat de red social.

---

## Qué sí entra

| Área | Qué hacemos |
|---|---|
| Vertical | Partida jugable y cómoda en portrait. Landscape solo si no estorba; prioridad = vertical. |
| Sprites | Dos gatos pixel propios: azul (hombre) y rosa (mujer). No assets de Motorola. |
| Globo de texto | En el turno activo, campo para escribir + nubecita sobre el personaje. |
| Animaciones | Pocas y cortas: idle, caminar, muerto. Sin cutscenes. |
| Sonidos | Disparo, explosión, daño, victoria, toque de botón. Con mute. |
| Efectos | Humo/chispas de explosión, temblor leve, números de daño. |
| HUD | Barras de vida, turno más legible, ángulo más claro. |
| Menú | Jugar, cómo se juega, créditos, salir. |

Paquetes nuevos permitidos:

- **`flame_audio`** (o `audioplayers`) para SFX.
- Una fuente pixel si hace falta.

Nada más. La arquitectura no se reescribe. Flame pinta; `GameSession` manda.

---

## Personajes (gatos pixel)

| Jugador | Color | Representa | Lado inicial |
|---|---|---|---|
| Jugador 1 | Azul | Hombre (gato) | Izquierda |
| Jugador 2 | Rosa | Mujer (gata) | Derecha |

- Pixel art propio, silueta de gato pequeña (aprox. 16–24 px de alto en el mundo).
- Se debe leer de lejos: orejas, color, dirección.
- HUD: se puede seguir diciendo JUGADOR 1 / JUGADOR 2, con el color azul/rosa (ya no rojo/azul de círculos).
- El cañón puede ser una línea o un sprite corto; no tapa la cara del gato.

---

## Modo vertical (cómodo)

Hoy la app fuerza landscape. En el MVP 2 el **modo principal es portrait**.

Idea de layout (celular en vertical):

```
┌─────────────────┐
│  HUD (vidas)    │
│                 │
│    ESCENARIO    │  ← mundo 2D (se escala y cabe)
│   🐱        🐱  │
│                 │
│  [nube texto]   │  ← si hay frase
├─────────────────┤
│ ← →   ▲ ▼  🔥   │  ← controles gordos, zona de pulgar
│ [ Escribe...  ] │  ← solo en tu turno
│      ENVIAR     │
└─────────────────┘
```

Reglas de comodidad:

- El escenario **no se aplasta**: el mundo puede seguir siendo 640×360 (u otro ratio fijo) y ocupar la parte de arriba, con bandas si hace falta.
- Los controles viven **abajo**, grandes, con `SafeArea` (gesto de atrás / notch).
- El teclado al escribir el globo **no tapa los controles ni el gato**: el campo de texto está abajo; al abrir el teclado se desplaza esa zona (`viewInsets`), no todo el canvas.
- Orientación: portrait + portraitUpsideDown. Quitar el lock landscape de `main.dart` y del `AndroidManifest`.
- Probar con una mano y con dos pulgares en el emulador Pixel 9.

No hace falta un segundo motor ni un mapa distinto. Solo layout Flutter + cámara que encaje el mundo en el hueco de arriba.

---

## Globo de texto (nubecita)

Durante **tu turno** (`idleTurn`) puedes mandar una frase corta. Se pinta como nube de cómic encima de tu gato.

### Cómo se usa

1. Es tu turno.
2. Escribes en el campo de abajo (ej. “¡Cuidado!”).
3. Pulsas **ENVIAR**.
4. Aparece una nubecita sobre tu personaje.
5. Se oculta sola a los pocos segundos (o al disparar / cambiar de turno).

Límites (para que no se desmadre):

- Solo el jugador del turno puede enviar.
- Una frase a la vez (la nueva reemplaza a la anterior).
- Tope de caracteres (aprox. 28–40), una línea o dos.
- Sin emojis raros ni formato rico; texto plano.
- En el MVP 2 el rival **también la ve** (mismo dispositivo). En online más adelante viajará el mismo evento.

### Arquitectura (evento, no el componente)

```
Say(playerId, text)  →  GameSession.apply  →  PlayerState.speech
```

- Nuevo evento: `Say`.
- `PlayerState` guarda `speechText` y `speechUntilTick` (o un `age`).
- Un `SpeechBubbleComponent` en Flame **solo pinta** (nube + texto).
- El campo de texto es un widget Flutter, como el HUD.
- Los sistemas de física/daño no saben de frases.

Así, luego un servidor puede reenviar `Say` sin tocar el sprite.

---

## Estilo visual

- 2D, pixel art, colores claros.
- Gatos pequeños, nítidos (nearest-neighbor).
- Nubecita blanca/crema, borde oscuro, colita hacia el gato. Estética Java 2000, no globo de iMessage.
- Terreno destructible: misma máscara, mejor pintado (pasto / tierra / borde).

---

## Assets

```
assets/
├── images/
│   ├── cat_blue.png            # spritesheet gato hombre
│   ├── cat_pink.png            # spritesheet gata mujer
│   ├── projectile.png
│   ├── explosion.png
│   ├── speech_bubble.png       # opcional; si no, se dibuja
│   └── ui/
└── audio/
    ├── sfx_shoot.wav
    ├── sfx_explode.wav
    ├── sfx_hurt.wav
    ├── sfx_win.wav
    ├── sfx_tap.wav
    └── sfx_say.wav             # opcional, pop de la nube
```

Reglas:

- Todo original o de licencia libre redistribuible.
- Un spritesheet por gato: idle / walk / dead.
- Mientras no estén los dibujos finales, pixel art provisional **de gato** (azul / rosa), no círculos.

---

## Arquitectura (no romper el MVP 1)

- Sonidos, animaciones y globos **leen** `GameState`. No calculan daño ni turnos.
- `SfxController` escucha la sesión: `Fire`, explosión, HP, `gameOver`, `Say`.
- Nada de audio ni texto dentro de `PhysicsSystem` / `DamageSystem`.
- Personajes: `SpriteAnimationComponent` (gatos).
- HUD, controles, campo de texto y menú: widgets Flutter.
- Orientación y teclado: solo `GameScreen` / `app.dart`, no el core.

Carpetas nuevas previstas:

```
lib/
├── theme/
│   └── retro_theme.dart
├── game/
│   ├── audio/
│   │   └── sfx_controller.dart
│   └── components/
│       └── speech_bubble_component.dart
└── screens/
    └── how_to_play_screen.dart
```

Eventos del MVP 2 (además de los del MVP 1):

- `Say(playerId, text)`

---

## Orden de implementación

Se construye por pasos, igual que el MVP 1.

### 1. Base de assets y tema retro

- Carpeta `assets/` + `pubspec.yaml`.
- Tema (azul gato, rosa gata, botones, fuente).
- Filtro nearest-neighbor.
- El juego aún puede verse como el MVP 1, pero ya carga imágenes.

### 2. Layout vertical cómodo — HECHO

- Permitir portrait; quitar el lock landscape.
- `GameScreen`: columna — escenario arriba (`GameWidget` con altura fija o `Expanded`), controles abajo.
- Botones más grandes, zona de pulgar, `SafeArea`.
- El mundo 640×360 se escala al hueco superior sin deformarse.
- Probar en el emulador en vertical antes de seguir.

### 3. Sprites de gatos — HECHO

- Quitar círculos rojo/azul.
- Jugador 1: gato azul (hombre). Jugador 2: gata rosa (mujer).
- Idle izquierda/derecha.
- Frame de muerto cuando HP = 0.
- Cañón que no tape la cara.

### 4. Animación de caminar — HECHO

- Al moverse (`Move` ≠ 0) walk en bucle.
- Al soltar, idle.
- Sin física nueva.

### 5. Proyectil y explosión con sprite — HECHO

- Bala con sprite (2–3 frames si cabe).
- Explosión: spritesheet corto o partículas simples.
- Quitar el destello geométrico cuando el sprite funcione.

### 6. Terreno y fondo más “juego viejo” — HECHO

- Mejor pintura de la máscara.
- Nubes pixeladas.
- Cielo en franjas, sin efectos modernos.

### 7. Globo de texto en el turno — HECHO

- Evento `Say` + campos en `PlayerState`.
- Campo “Escribe…” + **ENVIAR** visibles solo en `idleTurn`.
- Nubecita sobre el gato que habló; se oculta por tiempo o al cambiar de fase.
- Tope de caracteres; el teclado no come el escenario.
- El rival en el mismo celular ve la nube.

### 8. Sonidos + mute — HECHO

- `flame_audio` (o `audioplayers`).
- SFX: tap, disparo, explosión, daño, victoria, pop del globo (opcional).
- Mute en menú y/o HUD.
- Sin música larga (loop corto solo si sobra tiempo).

### 9. HUD mejorado — HECHO

- Barras de vida con color azul / rosa.
- Placa de turno más clara.
- Número de daño flotante.
- Controles retro, fáciles de pulsar en vertical.

### 10. Menú más completo — HECHO

- **JUGAR**.
- **CÓMO SE JUEGA** (mover, ángulo, disparar, cráter, escribir en el turno).
- **CRÉDITOS**.
- **SALIR**.
- Game over un poco más cuidado (`JUGAR NUEVAMENTE`).

### 11. Feedback de disparo — HECHO

- Puntos de previsualización de la parábola.
- Cámara que sigue un poco el proyectil y vuelve.
- Temblor corto al explotar.

### 12. Pase final en el emulador

- Pixel 9 **en vertical**: menú, partida, teclado + globo, mute, game over, reinicio.
- Comprobar que el teclado no tapa al gato ni a DISPARAR.
- Ajustar tamaños si un pulgar no llega.
- Quitar placeholders que queden.

---

## Checklist del MVP 2

- [x] Tema retro y carga de assets
- [x] Partida cómoda en vertical
- [x] Gato azul (hombre) y gata rosa (mujer)
- [x] Animación idle / caminar / muerto
- [x] Sprite de proyectil y explosión
- [x] Terreno y fondo más pixelados
- [x] Escribir en el turno y ver la nubecita
- [x] El teclado no rompe el layout
- [x] Sonidos de partida + mute
- [x] Barras de vida y HUD más claro
- [x] Números de daño
- [x] Menú: cómo jugar, créditos, salir
- [x] Preview de parábola
- [x] Cámara / temblor al explotar
- [ ] Partida completa revisada en vertical en el emulador

---

## Criterio de “ya está”

Se puede jugar **en vertical** con una mano razonable, se distinguen los dos gatos, y en el turno sale una frase en una nube sobre el personaje.

No hace falta arte de producción: hace falta que **ya no se sienta el prototipo de círculos en horizontal**.

Cuando esto cierre, el siguiente bloque grande es la **versión online** (salas, WebSockets, sync de `GameState` y del evento `Say`), no más reglas locales.
