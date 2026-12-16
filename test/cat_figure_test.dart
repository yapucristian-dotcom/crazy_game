import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/art/cat_figure.dart';

void main() {
  testWidgets('El retrato del gato azul y la gata rosa se pintan', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              CatPortrait(team: 0, size: 64),
              CatPortrait(team: 1, size: 64),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(CatPortrait), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  test('El dibujo vectorial no falla en idle, caminata ni muerto', () {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final cat = CatFigure(team: 0);
    cat.paint(canvas, const Size(32, 32), pose: CatPose.idle);
    cat.paint(canvas, const Size(32, 32), pose: CatPose.walk, walkPhase: 1.2);
    cat.paint(canvas, const Size(32, 32), pose: CatPose.dead);
    CatFigure(team: 1).paint(canvas, const Size(88, 88), pose: CatPose.idle);
    recorder.endRecording().dispose();
  });
}
