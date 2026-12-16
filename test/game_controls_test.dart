import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/core/models/fire_power.dart';
import 'package:crazy_game/theme/retro_theme.dart';
import 'package:crazy_game/widgets/game_controls.dart';

void main() {
  testWidgets('Los controles de mover, apuntar y disparar están visibles', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameControls(
            enabled: true,
            onMoveHold: (_) {},
            onAimHold: (_) {},
            onFire: () {},
          ),
        ),
      ),
    );

    expect(find.text('←'), findsOneWidget);
    expect(find.text('→'), findsOneWidget);
    expect(find.text('ÁNGULO'), findsOneWidget);
    expect(find.text('DISPARAR'), findsOneWidget);
    expect(find.text('POTENCIA'), findsOneWidget);
    expect(find.text('MEDIO'), findsOneWidget);
    expect(find.text('NIVELES'), findsOneWidget);
    expect(find.text('BARRA'), findsOneWidget);
    expect(find.text('ENVIAR'), findsNothing);
  });

  testWidgets('El botón de potencia recorre LEVE, MEDIO y FUERTE', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameControls(
            enabled: true,
            firePower: FirePower.medium,
            onCyclePower: () => taps++,
            onMoveHold: (_) {},
            onAimHold: (_) {},
            onFire: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('MEDIO'));
    expect(taps, 1);
  });

  testWidgets('El botón de potencia cambia de color según el nivel', (
    tester,
  ) async {
    Future<Color?> colorDe(FirePower power) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GameControls(
              enabled: true,
              firePower: power,
              onCyclePower: () {},
              onMoveHold: (_) {},
              onAimHold: (_) {},
              onFire: () {},
            ),
          ),
        ),
      );
      final box = tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
      return (box.decoration as BoxDecoration?)?.color;
    }

    expect(await colorDe(FirePower.light), RetroColors.powerLight);
    expect(await colorDe(FirePower.medium), RetroColors.powerMedium);
    expect(await colorDe(FirePower.strong), RetroColors.powerStrong);
  });

  testWidgets('En el turno se puede escribir y enviar una frase', (
    tester,
  ) async {
    String? said;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameControls(
            enabled: true,
            canSpeak: true,
            onSpeak: (text) => said = text,
            onMoveHold: (_) {},
            onAimHold: (_) {},
            onFire: () {},
          ),
        ),
      ),
    );

    expect(find.text('ENVIAR'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '¡Cuidado!');
    await tester.tap(find.text('ENVIAR'));
    await tester.pump();

    expect(said, '¡Cuidado!');

    expect(
      tester.getTopLeft(find.byType(TextField)).dy,
      lessThan(tester.getTopLeft(find.text('←')).dy),
    );

    final enviar = tester.widget<Text>(find.text('ENVIAR'));
    expect(enviar.style?.shadows, isNull);
  });

  testWidgets('El micrófono aparece cuando se puede grabar voz', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameControls(
            enabled: true,
            canSpeak: true,
            canRecordVoice: true,
            onStartVoice: () => taps++,
            onSpeak: (_) {},
            onMoveHold: (_) {},
            onAimHold: (_) {},
            onFire: () {},
          ),
        ),
      ),
    );

    expect(find.text('MIC'), findsOneWidget);
    await tester.tap(find.text('MIC'));
    expect(taps, 1);
  });

  testWidgets('Al grabar se ve el reloj de 7 segundos', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameControls(
            enabled: true,
            canSpeak: true,
            canRecordVoice: true,
            recordingVoice: true,
            voiceSeconds: 3,
            onStartVoice: () {},
            onCancelVoice: () {},
            onSendVoice: () {},
            onSpeak: (_) {},
            onMoveHold: (_) {},
            onAimHold: (_) {},
            onFire: () {},
          ),
        ),
      ),
    );

    expect(find.text('MIC'), findsNothing);
    expect(find.text('0:03 / 0:07'), findsOneWidget);
    expect(find.text('ENVIAR'), findsOneWidget);
  });

  testWidgets('El chip BARRA pide el modo continuo', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameControls(
            enabled: true,
            powerMode: PowerMode.levels,
            onTogglePowerMode: () => taps++,
            onMoveHold: (_) {},
            onAimHold: (_) {},
            onFire: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('BARRA'));
    expect(taps, 1);
  });

  testWidgets('En modo barra mantener DISPARAR carga y soltar dispara', (
    tester,
  ) async {
    double? charged;
    var instantFires = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameControls(
            enabled: true,
            powerMode: PowerMode.bar,
            onMoveHold: (_) {},
            onAimHold: (_) {},
            onFire: () => instantFires++,
            onFireCharged: (value) => charged = value,
          ),
        ),
      ),
    );

    expect(find.text('56%'), findsOneWidget);

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('DISPARAR')),
    );
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('SUELTA'), findsOneWidget);
    await gesture.up();
    await tester.pump();

    expect(instantFires, 0);
    expect(charged, isNotNull);
    expect(charged!, greaterThan(0.3));
    expect(charged!, lessThan(0.8));
  });
}
