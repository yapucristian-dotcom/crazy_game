# CRAZYCAT · Arte original para MIWI

Todo el arte es original. Lo dibujé con código: Python/PIL píxel por píxel para los sprites y mapas, y HTML/CSS renderizado con Chrome headless para las pantallas. No usa ningún recurso de DragonBound ni de otro juego.
Color de marca: naranja MIWI `#FF6A00` (con `#FF8A1F`, `#FFB067` y `#FFC43D`), sobre paneles azul noche `#171A3D` / `#232857`.

## Estructura

```
crazycat-art/
├─ crazycat_overview.png        tablero con todo (2400×1640)
├─ sprites/                     PNG con fondo transparente (los *_x4.png son vistas previas ampliadas 4×)
├─ maps/                        mapas por capas (1800×900)
├─ ui/                          mockups renderizados @2x
├─ ui_src/                      HTML/CSS editables de los mockups (style.css + *.html)
└─ src/                         sprites.py y maps.py (vuelve a generar todo con: python3 sprites.py && python3 maps.py)
```

## 1. Mobiles · `sprites/mobile_<nombre>.png`
Hoja horizontal de **384×64**: 6 frames de **64×64**. Todos miran a la **derecha** (para el rival, voltéalos en X). El punto de apoyo en el suelo está en x=32, y≈58.

| Frame | 0 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|
| Estado | idle A | idle B | disparo (retroceso) | disparo (fogonazo) | golpe | derrota |

Animación sugerida: idle 0↔1 a unos 3 fps; disparo 2→3 a unos 12 fps y vuelta a idle; golpe 4 por 250 ms; derrota 5 fijo.

| Archivo | Mobile | Piloto | Tiro 1 | Tiro 2 | SS |
|---|---|---|---|---|---|
| mobile_ovillotanque.png | **Ovillotanque**: tanque de ovillos | Naranjo | Ovillo (150) | Ovillo Rebotón (110, rebota 2 veces) | Madeja Gigante (450, cráter gigante) |
| mobile_pezcohete.png | **Pezcohete**: lanzacohetes de pescado | Capitán Bigotes | Sardina (140, poco viento) | Cardumen (3×70, se abre en el aire) | Atún Torpedo (420, perfora y estalla) |
| mobile_cajapulta.png | **Cajapulta**: catapulta de cartón | Sombra | Lata de Atún (160, parábola alta) | Caja Sorpresa (3×65) | Bomba de Arena (380, inmoviliza 1 turno) |
| mobile_michilaser.png | **Michiláser**: mecha con puntero láser | Nieve | Punto Rojo (130, ignora el viento) | Doble Destello (2×80) | Rayo Ronroneo (400, rayo recto que atraviesa) |

Stats (de 1 a 5; ataque / defensa / movilidad / dificultad): Ovillotanque 3/4/3/1 · Pezcohete 4/2/3/2 · Cajapulta 3/3/2/3 · Michiláser 5/2/4/4. Los daños son sugerencias para balancear.

## 2. Proyectiles
- `sprites/proj_<mobile>.png`: **72×24**, 3 frames de **24×24** en el orden **[tiro 1, tiro 2, SS]**. Apuntan a la derecha; rótalos según la velocidad.
- `sprites/projectiles_all.png`: **72×96**, con una fila por mobile en el orden ovillotanque, pezcohete, cajapulta, michilaser y columnas 1 / 2 / SS.
  - Ovillotanque: ovillo rosa · ovillo azul rebotón · madeja arcoíris
  - Pezcohete: sardina · cardumen (3 peces) · atún torpedo
  - Cajapulta: lata de atún · caja sorpresa · bolsa de arena
  - Michiláser: punto rojo · doble destello · segmento de rayo (se puede repetir en horizontal para alargarlo)

## 3. Efectos y terreno
- `sprites/explosion.png`: **384×64**, 6 frames de **64×64**: destello → bola de fuego chica → bola grande → fuego con humo → humo → humo disperso. Se ve bien a 15–20 fps, centrada en el impacto.
- `sprites/crater_mask_48.png`: círculo blanco de 48×48. Úsalo como **máscara de borrado** sobre la capa de suelo (en Canvas: `globalCompositeOperation = 'destination-out'`; en Flutter: `BlendMode.dstOut`). Escálalo según el radio del arma.
- `sprites/crater_rim_48.png`: borde de tierra oscura de 48×48 que se dibuja encima del agujero, sobre el suelo, para que el cráter quede natural.
- `sprites/terrain_chunks.png`: **32×8**, 4 trozos de **8×8** que salen volando como partículas (los 2 primeros llevan pasto).

## 4. Ítems · `sprites/items.png`
**192×32**, 6 íconos de **32×32**, en este orden:
0 Disparo doble · 1 Teletransporte · 2 Curar · 3 Bloqueo de viento · 4 Escudo · 5 Fuerza+

## 5. Mapas · `maps/`
Cada mapa tiene 3 capas de **1800×900**, pixel art dibujado a 450×225 y ampliado 4× con vecino más cercano:
| Capa | Archivo | Uso |
|---|---|---|
| Cielo (opaco) | `<mapa>_sky.png` | fondo fijo o con parallax muy lento |
| Fondo lejano (alfa) | `<mapa>_far.png` | parallax de 0.3 a 0.5; el mar de Bahía Bigote está en esta capa |
| Suelo destructible (alfa) | `<mapa>_ground.png` | colisión por canal alfa (alfa > 0 es sólido); los cráteres se borran aquí |
| Vista previa | `<mapa>_preview.png` / `_preview_small.png` (900×450) | minimapa o selector de mapa |

Mapas: `bahia_bigote` (costa con dos acantilados, mar en el centro, isla flotante en forma de bigote y una roca flotante) y `tejados_lima` (azoteas con balcones de madera, tanques de agua, tendederos y puentes de tablas entre edificios; si caes en un hueco, pierdes).
Escala recomendada: dibuja los mobiles a **2×** (128 px en coordenadas del mundo) sobre el mapa de 1800 px.

## 6. Mockups de UI · `ui/` (todos @2x)
| Archivo | Tamaño lógico | Pantalla |
|---|---|---|
| `ui/lobby.png` | 390×844 | Sala: nombre, 2 equipos de hasta 4, elección de mobile, chat y ¡LISTO! |
| `ui/seleccion_mobile.png` | 390×844 | Elegir mobile: stats y 3 tiros del seleccionado, y stats de los 4 |
| `ui/hud_portrait.png` | 390×844 | HUD vertical en Bahía Bigote: turno, timer, viento, HP de los equipos, minimapa, medidor de ángulo, trayectoria, barra de fuerza con marca del último tiro, tiros 1/2/SS, ítems, movimiento y chat |
| `ui/hud_landscape.png` | 844×390 | HUD horizontal en Tejados de Lima |
| `ui/resultados.png` | 390×844 | Resultados: equipo ganador, daño, aciertos, oro, XP y Volver a jugar |

Los HTML de `ui_src/` sirven de referencia para medidas y colores. Las fuentes son Lilita One y Baloo 2 (Google Fonts). Para volver a renderizar:
`google-chrome --headless=new --force-device-scale-factor=2 --window-size=390,844 --screenshot=out.png ui_src/hud_portrait.html`

## Cargar las hojas
**TypeScript / Canvas**
```ts
const FW = 64; // frame
ctx.imageSmoothingEnabled = false;
ctx.drawImage(sheet, frame * FW, 0, FW, FW, x - 32*s, y - 58*s, FW*s, FW*s);
```
**Flutter / Flame**
```dart
final sheet = SpriteSheet(image: await images.load('mobile_pezcohete.png'), srcSize: Vector2.all(64));
final idle = sheet.createAnimation(row: 0, stepTime: 0.33, from: 0, to: 2);
final shoot = sheet.createAnimation(row: 0, stepTime: 0.08, from: 2, to: 4, loop: false);
// Para que no se vea borroso: Paint()..filterQuality = FilterQuality.none
```
