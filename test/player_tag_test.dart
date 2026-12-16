import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/theme/retro_theme.dart';

void main() {
  test('La etiqueta usa el color del equipo del gato', () {
    expect(RetroColors.ofTeam(0), RetroColors.catBlue);
    expect(RetroColors.ofTeam(1), RetroColors.catPink);
    expect(PlayerId.player1.isAllyOf(PlayerId.player1), isTrue);
    expect(PlayerId.player1.isAllyOf(PlayerId.player2), isFalse);
  });
}
