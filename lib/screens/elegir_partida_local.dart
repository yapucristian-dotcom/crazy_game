import 'package:flutter/material.dart';

import '../game/core/models/mobile_catalogo.dart';
import '../game/core/models/nombres_mapa.dart';
import '../game/core/models/player_state.dart';
import '../game/core/session/local_game_session.dart';
import '../theme/retro_theme.dart';
import '../widgets/vista_previa_mapa.dart';
import 'game_screen.dart';

/// Antes de la partida local: mapa y mobile de cada jugador.
class ElegirPartidaLocal extends StatefulWidget {
  const ElegirPartidaLocal({super.key});

  @override
  State<ElegirPartidaLocal> createState() => _ElegirPartidaLocalState();
}

class _ElegirPartidaLocalState extends State<ElegirPartidaLocal> {
  String _mapa = NombresMapa.crazy;
  String _naranja = 'ovillotanque';
  String _azul = 'pezcohete';
  bool _corazaNaranja = false;
  bool _corazaAzul = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PARTIDA LOCAL')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('MAPA', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Crazy'),
                selected: _mapa == NombresMapa.crazy,
                onSelected: (_) => setState(() => _mapa = NombresMapa.crazy),
              ),
              ChoiceChip(
                label: const Text('Bahía Bigote'),
                selected: _mapa == 'bahia_bigote',
                onSelected: (_) => setState(() => _mapa = 'bahia_bigote'),
              ),
              ChoiceChip(
                label: const Text('Tejados de Lima'),
                selected: _mapa == 'tejados_lima',
                onSelected: (_) => setState(() => _mapa = 'tejados_lima'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          VistaPreviaMapa(mapa: _mapa),
          const SizedBox(height: 16),
          _fila(
            'Naranja',
            _naranja,
            (id) => setState(() => _naranja = id),
            coraza: _corazaNaranja,
            alCoraza: (valor) => setState(() => _corazaNaranja = valor),
          ),
          const SizedBox(height: 12),
          _fila(
            'Azul',
            _azul,
            (id) => setState(() => _azul = id),
            coraza: _corazaAzul,
            alCoraza: (valor) => setState(() => _corazaAzul = valor),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _empezar,
            child: const Text('EMPEZAR'),
          ),
        ],
      ),
    );
  }

  Widget _fila(
    String equipo,
    String actual,
    ValueChanged<String> alElegir, {
    required bool coraza,
    required ValueChanged<bool> alCoraza,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(equipo, style: const TextStyle(fontWeight: FontWeight.w800, color: RetroColors.ink)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final mobile in CatalogoMobiles.todos)
              ChoiceChip(
                label: Text(mobile.nombre),
                selected: mobile.id == actual,
                onSelected: (_) => alElegir(mobile.id),
              ),
            ChoiceChip(
              label: const Text('Coraza'),
              selected: coraza,
              onSelected: alCoraza,
            ),
          ],
        ),
      ],
    );
  }

  void _empezar() {
    final session = LocalGameSession(
      mapa: _mapa,
      seats: [
        MatchSeat(id: PlayerId.player1, team: 0, name: 'Naranja', mobile: _naranja, coraza: _corazaNaranja),
        MatchSeat(id: PlayerId.player2, team: 1, name: 'Azul', mobile: _azul, coraza: _corazaAzul),
      ],
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(session: session),
      ),
    );
  }
}
