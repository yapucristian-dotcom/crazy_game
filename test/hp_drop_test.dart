import 'package:flutter_test/flutter_test.dart';

import 'package:crazy_game/game/components/damage_number_component.dart';

void main() {
  test('hpDrop solo reporta bajadas de vida', () {
    expect(hpDrop(100, 72), 28);
    expect(hpDrop(10.4, 10.2), isNull);
    expect(hpDrop(40, 40), isNull);
    expect(hpDrop(20, 80), isNull);
  });
}
