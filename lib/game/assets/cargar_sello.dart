import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../core/models/sello_crater.dart';
import 'game_assets.dart';

/// Lee el alfa de la máscara del cráter una sola vez.
class CargarSello {
  CargarSello._();

  static Future<void>? _pendiente;

  static Future<void> asegurar() {
    final ya = _pendiente;
    if (ya != null) {
      return ya;
    }
    final carga = _leer();
    _pendiente = carga;
    return carga;
  }

  static Future<void> _leer() async {
    if (SelloCrater.alfa != null) {
      return;
    }
    final datos = await rootBundle.load(
      'packages/crazy_game/${GameAssets.craterMascara}',
    );
    final codec = await ui.instantiateImageCodec(datos.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    final imagen = frame.image;
    final ancho = imagen.width;
    final alto = imagen.height;
    final bytes = await imagen.toByteData(format: ui.ImageByteFormat.rawRgba);
    imagen.dispose();
    codec.dispose();
    if (bytes == null || ancho == 0 || alto == 0) {
      return;
    }
    final pixeles = bytes.buffer.asUint8List();
    final alfa = Uint8List(ancho * alto);
    for (var i = 0; i < alfa.length; i++) {
      alfa[i] = pixeles[i * 4 + 3];
    }
    SelloCrater.fijar(alfa, ancho);
  }
}
