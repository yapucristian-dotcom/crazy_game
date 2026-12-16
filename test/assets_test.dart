import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/assets/game_assets.dart';
import 'package:crazy_game/game/core/models/player_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Los placeholders de imagen se pueden cargar', () async {
    final placeholder = await rootBundle.load(GameAssets.placeholder);
    final pixel = await rootBundle.load(GameAssets.uiPixel);

    expect(placeholder.lengthInBytes, greaterThan(0));
    expect(pixel.lengthInBytes, greaterThan(0));
  });

  test('Los sprites de gato azul y gata rosa se pueden cargar', () async {
    final blue = await rootBundle.load(GameAssets.catBlue);
    final pink = await rootBundle.load(GameAssets.catPink);

    expect(blue.lengthInBytes, greaterThan(0));
    expect(pink.lengthInBytes, greaterThan(0));
    expect(GameAssets.catFor(PlayerId.player1), GameAssets.catBlue);
    expect(GameAssets.catFor(PlayerId.player2), GameAssets.catPink);
  });

  test('Los sprites de proyectil y explosión se pueden cargar', () async {
    final ball = await rootBundle.load(GameAssets.projectile);
    final boom = await rootBundle.load(GameAssets.explosion);

    expect(ball.lengthInBytes, greaterThan(0));
    expect(boom.lengthInBytes, greaterThan(0));
  });

  test('Los SFX se pueden cargar', () async {
    for (final name in GameAssets.sfxAll) {
      final data = await rootBundle.load('assets/audio/$name');
      expect(data.lengthInBytes, greaterThan(0));
    }
  });

  test('La música de fondo se puede cargar', () async {
    final data = await rootBundle.load('assets/audio/${GameAssets.bgm}');
    expect(data.lengthInBytes, greaterThan(0));
  });
}
