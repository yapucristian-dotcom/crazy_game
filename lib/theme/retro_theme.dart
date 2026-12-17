import 'package:flutter/material.dart';

import '../game/core/models/player_state.dart';

/// Paleta del minijuego, inspirada en GunBound: cielo de atardecer, paneles
/// metálicos azul oscuro con bisel y acentos dorados. Azul = gato hombre,
/// rosa = gata mujer.
class RetroColors {
  RetroColors._();

  static const Color catBlue = Color(0xFF4A9BFF);
  static const Color catBlueDark = Color(0xFF1B4FA8);
  static const Color catPink = Color(0xFFFF6BB5);
  static const Color catPinkDark = Color(0xFFB8307A);

  /// Texto claro sobre los paneles oscuros.
  static const Color ink = Color(0xFFF4F7FF);
  static const Color inkSoft = Color(0xFFB9C6E4);

  /// Placas claras (globos de cómic, diálogos).
  static const Color paper = Color(0xFFFFFBEA);
  static const Color paperFill = Color(0xFFFFF8DC);

  /// Panel metálico estilo GunBound.
  static const Color panel = Color(0xFF1E2C4A);
  static const Color panelDark = Color(0xFF111A2E);
  static const Color panelLight = Color(0xFF2E4270);
  static const Color bevelLight = Color(0xFF6C86BF);
  static const Color bevelDark = Color(0xFF080C18);
  static const Color slot = Color(0xFF0B1226);
  static const Color slotLine = Color(0xFF3A4E7E);

  static const Color gold = Color(0xFFFFC94D);
  static const Color goldDark = Color(0xFFB8801A);
  static const Color goldLight = Color(0xFFFFE9A8);

  /// Cielo de atardecer: azul noche arriba, violeta, naranja en el horizonte.
  static const Color sky = Color(0xFF2B3F8C);
  static const Color skyGame = Color(0xFF4E5FBA);
  static const Color skyTop = Color(0xFF1C2A66);
  static const Color skyBandTop = Color(0xFF2E3F94);
  static const Color skyBandMid = Color(0xFF6D63C2);
  static const Color skyBandLow = Color(0xFFCB7FB8);
  static const Color skyBandHorizon = Color(0xFFFFB27A);
  static const Color skyGlow = Color(0xFFFFE3A6);

  /// Cielo y mar del mapa Crazy: un degradado corto, sin atardecer.
  static const Color skyCleanTop = Color(0xFF6EB6EA);
  static const Color skyCleanBottom = Color(0xFFD4F1FF);
  static const Color waterCleanTop = Color(0xFF6EAEF0);
  static const Color waterCleanBottom = Color(0xFF2F6FBE);
  static const Color mountainFar = Color(0xFF7D6AB3);
  static const Color mountainMid = Color(0xFF55468F);
  static const Color mountainNear = Color(0xFF34295F);
  static const Color mountainSnow = Color(0xFFFFE6D2);
  static const Color waterDeep = Color(0xFF1A2B6E);
  static const Color water = Color(0xFF2E4EA8);
  static const Color waterLite = Color(0xFF5C8AE0);
  static const Color waterFoam = Color(0xFFE6F2FF);

  static const Color exitFill = Color(0xFFD8404A);
  static const Color exitInk = Color(0xFFFFFFFF);
  static const Color muteFill = Color(0xFF3E5A9E);
  static const Color rosterFill = Color(0xE6101A33);
  static const Color rosterLine = Color(0x99FFC94D);

  /// Marco alrededor del escenario: no es cielo del mapa, es el hueco
  /// donde no hay zoom ni juego.
  static const Color frame = Color(0xFF0A1020);

  static const Color powerLight = Color(0xFFFFE066);
  static const Color powerMedium = Color(0xFF3DCC6E);
  static const Color powerStrong = Color(0xFFE23B3B);
  static const Color fire = Color(0xFFFF6A2A);
  static const Color fireDark = Color(0xFFB53A12);
  static const Color sun = Color(0xFFFFD27A);
  static const Color sunCore = Color(0xFFFFF6D6);
  static const Color cloud = Color(0xFFFFF4EA);
  static const Color cloudShade = Color(0xFFE3B9D6);
  static const Color borderMuted = Color(0xFF5C6F9E);
  static const Color turnRing = Color(0xFFFFE066);
  static const Color deadFill = Color(0xFF9A9A9A);
  static const Color deadOutline = Color(0xFF5A5A5A);
  static const Color barrel = Color(0xFF9AA0A6);
  static const Color barrelShade = Color(0xFF5C6168);
  static const Color barrelHighlight = Color(0xFFD5D9DE);
  static const Color barrelOutline = Color(0xFF2F3338);
  static const Color barrelBore = Color(0xFF1A1C1F);
  static const Color scrim = Color(0xAA050814);
  static const Color allyName = Color(0xFFFFFFFF);
  static const Color enemyName = Color(0xFFE23B3B);
  static const Color hpBack = Color(0xFF16101A);
  static const Color hpFill = Color(0xFF41D65C);
  static const Color hpMid = Color(0xFFFFD23A);
  static const Color hpLow = Color(0xFFF04A3A);

  static Color ofTeam(int team) => team == 0 ? catBlue : catPink;

  static Color outlineOfTeam(int team) => team == 0 ? catBlueDark : catPinkDark;

  static Color ofPlayer(PlayerId id) => ofTeam(id.team);

  static Color outlineOfPlayer(PlayerId id) => outlineOfTeam(id.team);

  /// Verde, amarillo o rojo según la vida que quede (como en GunBound).
  static Color hpColor(double ratio) {
    if (ratio > 0.55) {
      return hpFill;
    }
    if (ratio > 0.25) {
      return hpMid;
    }
    return hpLow;
  }
}

/// Tema Material + helpers de dibujo.
class RetroTheme {
  RetroTheme._();

  static const String fontFamily = 'monospace';

  /// Sprites nítidos, sin suavizado (sensación Java / pixel).
  static const FilterQuality pixelFilter = FilterQuality.none;

  static Paint pixelPaint([Color? color]) {
    return Paint()
      ..filterQuality = pixelFilter
      ..isAntiAlias = false
      ..color = color ?? Colors.white;
  }

  static ThemeData material() {
    return ThemeData(
      useMaterial3: false,
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: RetroColors.frame,
      colorScheme: ColorScheme.fromSeed(
        seedColor: RetroColors.catBlue,
        brightness: Brightness.dark,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: primaryButton()),
    );
  }

  static ButtonStyle primaryButton({Color background = RetroColors.catBlue}) {
    return ElevatedButton.styleFrom(
      backgroundColor: background,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 14),
      textStyle: const TextStyle(
        fontFamily: fontFamily,
        fontSize: 18,
        fontWeight: FontWeight.bold,
        letterSpacing: 2,
      ),
    );
  }

  static BoxDecoration plate({Color? border, double width = 1}) {
    return BoxDecoration(
      color: RetroColors.panel,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(
        color: border ?? RetroColors.borderMuted,
        width: width,
      ),
    );
  }

  /// Panel metálico con bisel: claro arriba-izquierda, oscuro abajo-derecha.
  static BoxDecoration metalPanel({
    double radius = 10,
    Color? border,
    bool sunken = false,
  }) {
    // Flutter no permite bordes de distinto color con esquinas redondeadas,
    // así que el bisel se simula con el degradado y dos sombras muy cortas:
    // una clara hacia arriba y otra oscura hacia abajo (o al revés si va hundido).
    final light = sunken ? RetroColors.bevelDark : RetroColors.bevelLight;
    final dark = sunken ? RetroColors.bevelLight : RetroColors.bevelDark;
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: sunken
            ? const [RetroColors.slot, RetroColors.panelDark]
            : const [
                RetroColors.panelLight,
                RetroColors.panel,
                RetroColors.panelDark,
              ],
      ),
      border: Border.all(
        color:
            border ?? (sunken ? RetroColors.bevelDark : RetroColors.slotLine),
        width: 1.6,
      ),
      boxShadow: [
        BoxShadow(color: light, offset: const Offset(0, -1.2)),
        BoxShadow(color: dark, offset: const Offset(0, 1.2)),
        if (!sunken)
          const BoxShadow(
            color: Color(0x66000000),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
      ],
    );
  }

  /// Botón con bisel y color propio (flechas, disparar, salir…).
  static BoxDecoration bevelButton(
    Color base, {
    double radius = 10,
    bool pressed = false,
    bool crisp = false,
  }) {
    final hsl = HSLColor.fromColor(base);
    final top = hsl
        .withLightness((hsl.lightness + 0.16).clamp(0.0, 1.0))
        .toColor();
    final bottom = hsl
        .withLightness((hsl.lightness - 0.16).clamp(0.0, 1.0))
        .toColor();
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: pressed ? [bottom, base] : [top, base, bottom],
      ),
      border: Border.all(color: RetroColors.bevelDark, width: 1.4),
      // En botones chicos (ENVIAR, MIC) la sombra con blur se ve borrosa.
      boxShadow: pressed || crisp
          ? null
          : const [
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 3,
                offset: Offset(0, 2),
              ),
            ],
    );
  }

  /// Texto con borde oscuro, legible sobre cualquier fondo del mapa.
  static List<Shadow> outlineShadows([Color color = const Color(0xFF0A1020)]) {
    return [
      Shadow(color: color, offset: const Offset(1, 0)),
      Shadow(color: color, offset: const Offset(-1, 0)),
      Shadow(color: color, offset: const Offset(0, 1)),
      Shadow(color: color, offset: const Offset(0, -1)),
      Shadow(color: color, offset: const Offset(1, 1)),
      Shadow(color: color, offset: const Offset(-1, 1)),
    ];
  }
}
