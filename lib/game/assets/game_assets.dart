import '../core/models/player_state.dart';

/// Rutas de imágenes. Gato azul = J1 (hombre), gata rosa = J2 (mujer).
class GameAssets {
  GameAssets._();

  static const String placeholder = 'assets/images/placeholder.png';
  static const String uiPixel = 'assets/images/ui/pixel.png';
  static const String catBlue = 'assets/images/cat_blue.png';
  static const String catPink = 'assets/images/cat_pink.png';
  static const String projectile = 'assets/images/projectile.png';
  static const String explosion = 'assets/images/explosion.png';

  static const String sprites = 'assets/crazycat/sprites/';
  static const String mapas = 'assets/crazycat/maps/';

  static String mobile(String id) => '${sprites}mobile_$id.png';
  static String mobileCoraza(String id) => '${sprites}mobile_${id}_coraza.png';
  static String proyectil(String id) => '${sprites}proj_$id.png';
  static const String satelite = '${sprites}satelite_michisat.png';
  static const String rayosGatelite = '${sprites}rayos_gatelite.png';
  static const String explosionHoja = '${sprites}explosion.png';
  static const String craterMascara = '${sprites}crater_mask_48.png';
  static const String craterBorde = '${sprites}crater_rim_48.png';
  static const String trozos = '${sprites}terrain_chunks.png';
  static const String items = '${sprites}items.png';
  static String capa(String mapa, String capa) => '$mapas${mapa}_$capa.png';

  static const double sateliteFrameAncho = 40;
  static const double sateliteFrameAlto = 32;
  static const double rayoCeldaAncho = 64;
  static const double rayoCeldaAlto = 128;
  static const double rayoImpactoX = 32;
  static const double rayoImpactoY = 124;

  static const double proyectilFrame = 24;
  static const int proyectilFrames = 3;
  static const double explosionHojaFrame = 64;
  static const int explosionHojaFrames = 6;
  static const double trozoFrame = 8;
  static const int trozoFrames = 4;

  static const double projectileFrameSize = 8;
  static const int projectileFrameCount = 3;
  static const double projectileDisplaySize = 10;
  static const double projectileStepTime = 0.07;

  static const double explosionFrameSize = 32;
  static const int explosionFrameCount = 4;
  static const double explosionDisplaySize = 64;

  /// Un frame del spritesheet: idle | walkA | walkB | muerto.
  static const double catFrameSize = 24;
  static const int catIdleFrame = 0;
  static const int catWalkFrameA = 1;
  static const int catWalkFrameB = 2;
  static const int catDeadFrame = 3;
  static const int catFrameCount = 4;
  static const double catWalkStepTime = 0.12;

  /// Tamaño en el mundo. Un poco más alto que el radio de colisión (orejas).
  static const double catDisplaySize = 32;

  static String catForTeam(int team) => team == 0 ? catBlue : catPink;

  static String catFor(PlayerId id) => catForTeam(id.team);

  /// Prefijo de Flame cuando crazy_game se usa como paquete (MiwiChat).
  static const String audioPrefix = 'packages/crazy_game/assets/audio/';

  static const String sfxTap = 'sfx_tap.wav';
  static const String sfxShoot = 'sfx_shoot.wav';
  static const String sfxExplode = 'sfx_explode.wav';
  static const String sfxHurt = 'sfx_hurt.wav';
  static const String sfxWin = 'sfx_win.wav';
  static const String sfxSay = 'sfx_say.wav';
  static const String sfxBounce = 'sfx_bounce.wav';
  static const String sfxSs = 'sfx_ss.wav';
  static const String sfxItem = 'sfx_item.wav';
  static const String sfxWind = 'sfx_wind.wav';
  static const String bgm = 'bgm_console.mp3';

  static const List<String> sfxAll = [
    sfxTap,
    sfxShoot,
    sfxExplode,
    sfxHurt,
    sfxWin,
    sfxSay,
  ];
}
