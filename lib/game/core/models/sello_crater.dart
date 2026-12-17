import 'dart:typed_data';

/// Alfa de `crater_mask_48`, compartido por anfitrión e invitado.
/// Lo llena el cargador de imágenes. Si está vacío, el cráter sigue siendo un círculo.
class SelloCrater {
  SelloCrater._();

  static Uint8List? alfa;
  static int lado = 0;

  static void fijar(Uint8List bytes, int ancho) {
    alfa = bytes;
    lado = ancho;
  }

  static void limpiar() {
    alfa = null;
    lado = 0;
  }
}
