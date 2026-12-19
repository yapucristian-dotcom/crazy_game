import 'package:crazy_game/game/components/suavizado_vista.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('El rival recorre la foto en 50 ms y un salto grande se pega', () {
    final vista = SuavizadoVista();
    vista.seguir(10, 20, 0.016, propio: false, alInstante: false);
    expect(vista.x, 10);
    expect(vista.y, 20);

    vista.seguir(16, 20, 0.025, propio: false, alInstante: false);
    expect(vista.x, closeTo(13, 0.01));

    vista.seguir(16, 20, 0.025, propio: false, alInstante: false);
    expect(vista.x, 16);

    vista.seguir(80, 20, 0.016, propio: false, alInstante: false);
    expect(vista.x, 80);
  });

  test('El gato propio ajusta un error chico y pega uno grande', () {
    final vista = SuavizadoVista();
    vista.seguir(0, 0, 0.016, propio: true, alInstante: false);

    vista.seguir(8, 0, 0.05, propio: true, alInstante: false);
    expect(vista.x, closeTo(4, 0.01));

    vista.seguir(8, 0, 0.05, propio: true, alInstante: false);
    expect(vista.x, 8);

    vista.seguir(30, 0, 0.016, propio: true, alInstante: false);
    expect(vista.x, 30);
  });

  test('La bala ajena se adelanta un poco con su velocidad', () {
    final vista = SuavizadoVista();
    vista.seguir(10, 20, 0.016, propio: false, alInstante: false);
    vista.adelantar(100, 0, 0.02);
    expect(vista.x, closeTo(12, 0.01));
    vista.adelantar(100, 0, 0.04);
    expect(vista.x, closeTo(15, 0.01));
  });

  test('Mientras camino la pintura sigue al estado', () {
    final vista = SuavizadoVista();
    vista.seguir(0, 0, 0.016, propio: true, alInstante: true);
    vista.seguir(40, 0, 0.016, propio: true, alInstante: true);
    expect(vista.x, 40);
  });
}
