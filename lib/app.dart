import 'package:flutter/material.dart';

import 'screens/main_menu_screen.dart';
import 'theme/retro_theme.dart';

/// Raíz de la aplicación. Tema retro compartido (azul / rosa).
class CrazyApp extends StatelessWidget {
  const CrazyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CRAZYCAT',
      debugShowCheckedModeBanner: false,
      theme: RetroTheme.material(),
      home: const MainMenuScreen(),
    );
  }
}

/// Entrada embebida en otra app (MiwiChat). Mantiene el tema y un Navigator propio.
class CrazyCatShell extends StatelessWidget {
  const CrazyCatShell({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: RetroTheme.material(),
      child: Navigator(
        onGenerateRoute: (settings) {
          return MaterialPageRoute<void>(
            builder: (_) => const MainMenuScreen(),
          );
        },
      ),
    );
  }
}
