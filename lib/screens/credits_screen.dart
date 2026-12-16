import 'package:flutter/material.dart';

import 'info_screen.dart';

class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const InfoScreen(
      title: 'CRÉDITOS',
      children: [
        InfoBlock(
          heading: 'CRAZCAT',
          body:
              'Minijuego 2D por turnos hecho en Flutter + Flame. Inspirado en la mecánica del Crazy de Motorola y en Worms: mover, apuntar y disparar. No usa assets de Motorola.',
        ),
        InfoBlock(
          heading: 'ARTE Y SONIDO',
          body:
              'Los gatos se dibujan en vector. Proyectil, explosión y efectos de sonido son originales de este proyecto (pixel art y WAV cortos). La música de fondo es The Console of My Dreams, de djartmusic.',
        ),
        InfoBlock(
          heading: 'REGLAS',
          body:
              'El núcleo del juego (daño, turnos, terreno) es Dart puro. Flame solo pinta. El HUD y el menú son widgets Flutter.',
        ),
      ],
    );
  }
}
