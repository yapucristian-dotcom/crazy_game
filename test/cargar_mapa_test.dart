import 'package:crazy_game/game/assets/cargar_mapa.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Bahía Bigote arma la máscara con el alfa del suelo', () async {
    final suelo = await CargarMapa.suelo('bahia_bigote');
    expect(suelo, isNotNull);
    expect(suelo!.ancho, 1800);
    expect(suelo.alto, 900);
    expect(suelo.mascara.width, 1800);
    expect(suelo.mascara.height, 900);

    var solidas = 0;
    var aire = 0;
    for (var i = 0; i < suelo.mascara.cells.length; i += 40) {
      if (suelo.mascara.cells[i] == 1) {
        solidas++;
      } else {
        aire++;
      }
    }
    expect(solidas, greaterThan(100));
    expect(aire, greaterThan(100));
  });
}
