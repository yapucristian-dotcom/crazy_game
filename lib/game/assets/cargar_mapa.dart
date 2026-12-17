import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../core/models/terrain_mask.dart';
import 'game_assets.dart';

/// Suelo ya decodificado: la máscara sale del alfa y los píxeles se pintan.
class SueloCargado {
  const SueloCargado({
    required this.mascara,
    required this.pixeles,
    required this.ancho,
    required this.alto,
  });

  final TerrainMask mascara;
  final Uint8List pixeles;
  final int ancho;
  final int alto;
}

/// Lee el PNG de suelo fuera de la simulación. El núcleo no usa Flame ni dart:ui.
class CargarMapa {
  CargarMapa._();

  static const conocidos = ['bahia_bigote', 'tejados_lima'];

  static bool conocido(String? id) => id != null && conocidos.contains(id);

  static Future<SueloCargado?> suelo(String id) async {
    if (!conocido(id)) {
      return null;
    }
    final datos = await rootBundle.load(
      'packages/crazy_game/${GameAssets.capa(id, 'ground')}',
    );
    final codec = await ui.instantiateImageCodec(datos.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    final imagen = frame.image;
    final ancho = imagen.width;
    final alto = imagen.height;
    final bytes = await imagen.toByteData(format: ui.ImageByteFormat.rawRgba);
    imagen.dispose();
    codec.dispose();
    if (bytes == null) {
      return null;
    }
    final pixeles = Uint8List.fromList(bytes.buffer.asUint8List());
    final alfa = Uint8List(ancho * alto);
    for (var i = 0; i < alfa.length; i++) {
      alfa[i] = pixeles[i * 4 + 3];
    }
    return SueloCargado(
      mascara: TerrainMask.fromAlpha(width: ancho, height: alto, alpha: alfa),
      pixeles: pixeles,
      ancho: ancho,
      alto: alto,
    );
  }
}
