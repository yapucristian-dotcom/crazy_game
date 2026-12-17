import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/app.dart';
import 'package:crazy_game/widgets/vista_previa_mapa.dart';

void main() {
  testWidgets('El menú muestra el título y el botón Jugar', (tester) async {
    await tester.pumpWidget(const CrazyApp());

    expect(find.text('CRAZCAT'), findsOneWidget);
    expect(find.text('JUGAR'), findsOneWidget);
    expect(find.text('gato'), findsOneWidget);
    expect(find.text('gata'), findsOneWidget);
    expect(find.text('SONIDO: ON'), findsOneWidget);
    expect(find.text('CÓMO SE JUEGA'), findsOneWidget);
    expect(find.text('CRÉDITOS'), findsOneWidget);
    expect(find.text('SALIR'), findsOneWidget);

    await tester.tap(find.text('SONIDO: ON'));
    await tester.pump();
    expect(find.text('SONIDO: OFF'), findsOneWidget);

    await tester.tap(find.text('SONIDO: OFF'));
    await tester.pump();
    expect(find.text('SONIDO: ON'), findsOneWidget);
  });

  testWidgets('CÓMO SE JUEGA y CRÉDITOS abren sus pantallas', (tester) async {
    await tester.pumpWidget(const CrazyApp());

    await tester.tap(find.text('CÓMO SE JUEGA'));
    await tester.pumpAndSettle();
    expect(find.text('MOVER'), findsOneWidget);
    expect(find.text('ÁNGULO'), findsOneWidget);
    expect(find.text('MAPA'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('POTENCIA'), 80);
    expect(find.text('POTENCIA'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('DISPARAR'), 80);
    expect(find.text('DISPARAR'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('ESCRIBIR'), 80);
    expect(find.text('ESCRIBIR'), findsOneWidget);

    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('CRÉDITOS'));
    await tester.pumpAndSettle();
    expect(find.text('ARTE Y SONIDO'), findsOneWidget);
  });

  testWidgets('Al elegir el mapa se ve su vista previa', (tester) async {
    await tester.pumpWidget(const CrazyApp());
    await tester.tap(find.text('JUGAR'));
    await tester.pumpAndSettle();

    expect(find.byType(VistaPreviaMapa), findsOneWidget);
    expect(
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Crazy')).selected,
      isTrue,
    );

    await tester.tap(find.text('Bahía Bigote'));
    await tester.pump();
    expect(_imagenDe('bahia_bigote_preview'), findsOneWidget);

    await tester.tap(find.text('Tejados de Lima'));
    await tester.pump();
    expect(_imagenDe('tejados_lima_preview'), findsOneWidget);
  });
}

Finder _imagenDe(String nombre) {
  return find.byWidgetPredicate((widget) {
    final image = widget;
    if (image is! Image) {
      return false;
    }
    final provider = image.image;
    return provider is AssetImage && provider.assetName.contains(nombre);
  });
}
