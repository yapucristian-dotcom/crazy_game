import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/audio/sfx_cues.dart';
import 'package:crazy_game/game/core/events/game_event.dart';
import 'package:crazy_game/game/core/models/player_state.dart';
import 'package:crazy_game/game/core/session/local_game_session.dart';

void main() {
  test('Fire dispara el cue de disparo', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final before = SfxSnapshot.from(session.state);
    session.apply(const Fire(playerId: PlayerId.player1));
    final after = SfxSnapshot.from(session.state);

    expect(SfxSnapshot.cues(before, after), contains(SfxKind.shoot));
  });

  test('Say dispara el cue del globo', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final before = SfxSnapshot.from(session.state);
    session.apply(const Say(playerId: PlayerId.player1, text: 'Hola'));
    final after = SfxSnapshot.from(session.state);

    expect(SfxSnapshot.cues(before, after), [SfxKind.say]);
  });

  test('Bajar HP dispara el cue de daño', () {
    final session = LocalGameSession(openingPlayer: PlayerId.player1);
    final before = SfxSnapshot.from(session.state);
    session.state.player2.hp = 40;
    final after = SfxSnapshot.from(session.state);

    expect(SfxSnapshot.cues(before, after), [SfxKind.hurt]);
  });
}
