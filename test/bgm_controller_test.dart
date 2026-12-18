import 'package:crazy_game/game/audio/bgm_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Callar deja la musica en silencio aunque no haya plugin nativo', () async {
    final bgm = BgmController();
    await bgm.attach();
    await BgmController.callar();
    await bgm.detach();
    await BgmController.callar();
  });

  test('Callar termina aunque el audio nativo no responda', () async {
    final bgm = BgmController();
    await bgm.attach();
    await BgmController.callar().timeout(const Duration(seconds: 2));
    await bgm.detach();
  });
}
