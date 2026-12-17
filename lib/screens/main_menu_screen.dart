import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/art/cat_figure.dart';
import '../game/audio/audio_settings.dart';
import '../game/audio/bgm_controller.dart';
import '../theme/retro_theme.dart';
import 'credits_screen.dart';
import 'elegir_partida_local.dart';
import 'how_to_play_screen.dart';

/// Menú principal: jugar, cómo se juega, créditos y salir.
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  @override
  void initState() {
    super.initState();
    BgmController.warmUp();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'CRAZCAT',
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                    color: RetroColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '2 jugadores  ·  mismo dispositivo',
                  style: TextStyle(
                    fontSize: 14,
                    color: RetroColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 12),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _CatPreview(
                      team: 0,
                      label: 'gato',
                      color: RetroColors.catBlue,
                    ),
                    SizedBox(width: 28),
                    _CatPreview(
                      team: 1,
                      label: 'gata',
                      color: RetroColors.catPink,
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ElegirPartidaLocal(),
                      ),
                    );
                  },
                  child: const Text('JUGAR'),
                ),
                const SizedBox(height: 10),
                _MenuLink(
                  label: 'CÓMO SE JUEGA',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HowToPlayScreen(),
                      ),
                    );
                  },
                ),
                _MenuLink(
                  label: 'CRÉDITOS',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CreditsScreen(),
                      ),
                    );
                  },
                ),
                ListenableBuilder(
                  listenable: AudioSettings.instance,
                  builder: (context, _) {
                    final muted = AudioSettings.instance.muted;
                    return _MenuLink(
                      label: muted ? 'SONIDO: OFF' : 'SONIDO: ON',
                      onPressed: AudioSettings.instance.toggle,
                    );
                  },
                ),
                _MenuLink(
                  label: 'SALIR',
                  onPressed: () {
                    final interno = Navigator.of(context);
                    if (interno.canPop()) {
                      interno.pop();
                      return;
                    }
                    final externo = Navigator.of(context, rootNavigator: true);
                    if (externo.canPop()) {
                      externo.pop();
                      return;
                    }
                    SystemNavigator.pop();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuLink extends StatelessWidget {
  const _MenuLink({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      child: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: RetroColors.ink,
        ),
      ),
    );
  }
}

class _CatPreview extends StatelessWidget {
  const _CatPreview({
    required this.team,
    required this.label,
    required this.color,
  });

  final int team;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CatPortrait(team: team, size: 88),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
