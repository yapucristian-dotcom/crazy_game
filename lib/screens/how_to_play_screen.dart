import 'package:flutter/material.dart';

import 'info_screen.dart';

/// Instrucciones locales: mover, apuntar, disparar, cráter y globo.
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const InfoScreen(
      title: 'CÓMO SE JUEGA',
      children: [
        InfoBlock(
          heading: 'TURNOS',
          body:
              'Dos jugadores en el mismo celular. El gato azul es el jugador 1; la gata rosa, el 2. Cada uno mueve, apunta y dispara en su turno.',
        ),
        InfoBlock(
          heading: 'MAPA',
          body:
              'En el escenario arrastra con un dedo para recorrer el mapa. Pellizca con dos dedos para acercar o alejar. Al cambiar de turno la cámara vuelve al gato que juega.',
        ),
        InfoBlock(
          heading: 'MOVER',
          body:
              'Mantén ← o → para caminar (también por el techo del centro y por debajo). La mira se voltea al mismo ángulo del otro lado. En cada turno solo avanzas 3 anchos de gato; igual puedes girar la mira. Las paredes altas no se suben.',
        ),
        InfoBlock(
          heading: 'ÁNGULO',
          body:
              'Con ▲ y ▼ subes o bajas el cañón. El disparo sale en parábola.',
        ),
        InfoBlock(
          heading: 'POTENCIA',
          body:
              'Junto a DISPARAR eliges cómo apuntar la fuerza: NIVELES (LEVE, MEDIO o FUERTE, un toque cambia) o BARRA (como GunBound: mantén DISPARAR y suelta cuando llegue al punto que quieres; al llenarse dispara sola).',
        ),
        InfoBlock(
          heading: 'DISPARAR',
          body:
              'En NIVELES, un toque en DISPARAR suelta el tiro. En BARRA, mantén y suelta. Si la bala pega en el suelo o en un gato, abre un cráter y hace daño según la distancia.',
        ),
        InfoBlock(
          heading: 'ESCRIBIR',
          body:
              'En tu turno puedes escribir una frase corta y pulsar ENVIAR. Sale una nubecita sobre tu gato. El otro también la ve.',
        ),
      ],
    );
  }
}
