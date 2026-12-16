import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../theme/retro_theme.dart';
import 'assets/game_assets.dart';
import 'components/aim_preview_component.dart';
import 'components/cloud_component.dart';
import 'components/damage_number_component.dart';
import 'components/explosion_component.dart';
import 'components/player_component.dart';
import 'components/projectile_component.dart';
import 'components/scenery_component.dart';
import 'components/shot_camera.dart';
import 'components/sky_component.dart';
import 'components/speech_bubble_component.dart';
import 'components/terrain_component.dart';
import 'components/water_component.dart';
import 'config/game_config.dart';
import 'core/events/game_event.dart';
import 'core/session/game_session.dart';

/// Mundo Flame del minijuego.
///
/// Lee [GameSession.state] y emite [Tick] a 60 Hz. No decide reglas.
class CrazyGame extends FlameGame {
  CrazyGame({required this.session, this.startOnLoad = true})
      : super(
          camera: CameraComponent.withFixedResolution(
            width: GameConfig.viewWidth.toDouble(),
            height: GameConfig.viewHeight.toDouble(),
          ),
        ) {
    _shotCamera = ShotCamera(camera);
  }

  final GameSession session;
  final bool startOnLoad;
  late final TerrainComponent _terrain;
  late final ShotCamera _shotCamera;
  double _tickAccumulator = 0;
  int _seenTerrainVersion = -1;
  int _seenCarves = 0;

  @override
  Color backgroundColor() => RetroColors.skyTop;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    images.prefix = 'packages/crazy_game/';
    await images.loadAll([
      GameAssets.placeholder,
      GameAssets.uiPixel,
      GameAssets.projectile,
      GameAssets.explosion,
    ]);

    if (startOnLoad) {
      session.apply(const StartMatch());
    }

    _shotCamera.attach(session.state);

    _terrain = TerrainComponent(mask: session.state.terrain);
    _seenTerrainVersion = session.state.terrainVersion;
    session.addListener(_onSessionChanged);
    await world.add(SkyComponent());
    await world.add(WaterComponent());
    await world.add(_terrain);
    await world.add(SceneryComponent());
    await world.addAll([
      for (final player in session.state.players)
        PlayerComponent(
          session: session,
          playerId: player.id,
        ),
      ProjectileComponent(
        session: session,
        frames: [
          for (var i = 0; i < GameAssets.projectileFrameCount; i++)
            _sheetSprite(
              GameAssets.projectile,
              frame: i,
              frameSize: GameAssets.projectileFrameSize,
            ),
        ],
      ),
      ExplosionComponent(
        session: session,
        frames: [
          for (var i = 0; i < GameAssets.explosionFrameCount; i++)
            _sheetSprite(
              GameAssets.explosion,
              frame: i,
              frameSize: GameAssets.explosionFrameSize,
            ),
        ],
      ),
      SpeechBubbleComponent(session: session),
      DamageNumberComponent(session: session),
      AimPreviewComponent(session: session),
    ]);
    _addClouds();
  }

  @override
  void update(double dt) {
    final frameDt = dt > 0.05 ? 0.05 : dt;
    _tickAccumulator += frameDt;
    while (_tickAccumulator >= GameConfig.tickDt) {
      session.apply(const Tick());
      _tickAccumulator -= GameConfig.tickDt;
    }
    _shotCamera.update(frameDt, session.state);
    super.update(dt);
  }

  double get lookZoom => _shotCamera.zoom;

  void beginUserLook() => _shotCamera.beginUserLook();

  void endUserLook() => _shotCamera.endUserLook();

  void setLookZoom(double zoom) => _shotCamera.setZoom(zoom);

  void panLook(double dx, double dy) => _shotCamera.panBy(dx, dy);

  @override
  void onRemove() {
    session.removeListener(_onSessionChanged);
    super.onRemove();
  }

  Sprite _sheetSprite(
    String path, {
    required int frame,
    required double frameSize,
  }) {
    return Sprite(
      images.fromCache(path),
      srcPosition: Vector2(frame * frameSize, 0),
      srcSize: Vector2.all(frameSize),
    );
  }

  void _onSessionChanged() {
    final state = session.state;
    _terrain.useMask(state.terrain);
    if (state.terrainVersion == _seenTerrainVersion) {
      return;
    }
    _seenTerrainVersion = state.terrainVersion;
    final carves = state.carves;
    if (carves.length > _seenCarves) {
      // Solo se repinta el trozo de mapa que cambió; el resto sigue cacheado.
      for (var i = _seenCarves; i < carves.length; i++) {
        _terrain.markDirtyArea(carves[i].x, carves[i].y, carves[i].r);
      }
    } else {
      _terrain.markDirty();
    }
    _seenCarves = carves.length;
  }

  void _addClouds() {
    world.addAll([
      CloudComponent(position: Vector2(160, 62), pixelSize: 4, speed: 7),
      CloudComponent(position: Vector2(420, 40), pixelSize: 3.2, speed: 5),
      CloudComponent(position: Vector2(640, 90), pixelSize: 2.4, speed: 4),
      CloudComponent(position: Vector2(890, 48), pixelSize: 3.4, speed: 6),
      CloudComponent(position: Vector2(1140, 120), pixelSize: 2.2, speed: 3.5),
      CloudComponent(position: Vector2(300, 140), pixelSize: 1.8, speed: 3),
    ]);
  }
}
