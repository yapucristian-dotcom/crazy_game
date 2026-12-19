import 'dart:async' as async;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../theme/retro_theme.dart';
import 'assets/cargar_mapa.dart';
import 'assets/cargar_sello.dart';
import 'assets/game_assets.dart';
import 'components/aim_preview_component.dart';
import 'components/capa_parallax.dart';
import 'components/cloud_component.dart';
import 'components/damage_number_component.dart';
import 'components/efectos_terreno.dart';
import 'components/explosion_component.dart';
import 'components/medidor_angulo.dart';
import 'components/player_component.dart';
import 'components/projectile_component.dart';
import 'components/rayos_component.dart';
import 'components/scenery_component.dart';
import 'components/shot_camera.dart';
import 'components/sky_component.dart';
import 'components/speech_bubble_component.dart';
import 'components/terrain_component.dart';
import 'components/water_component.dart';
import 'config/game_config.dart';
import 'core/events/game_event.dart';
import 'core/models/mobile_catalogo.dart';
import 'core/session/game_session.dart';
import 'core/session/local_game_session.dart';
import 'core/session/snapshot_game_session.dart';

/// Mundo Flame del minijuego.
///
/// Lee [GameSession.state] y emite [Tick] a 60 Hz. No decide reglas.
class CrazyGame extends FlameGame {
  CrazyGame({
    required this.session,
    this.startOnLoad = true,
    this.seguirEnFondo = false,
  }) : super(
          camera: CameraComponent.withFixedResolution(
            width: GameConfig.viewWidth.toDouble(),
            height: GameConfig.viewHeight.toDouble(),
          ),
        ) {
    _shotCamera = ShotCamera(camera);
  }

  final GameSession session;
  final bool startOnLoad;

  /// El anfitrión simula la partida. Si el celular se minimiza, Flame deja
  /// de pintar, pero el reloj tiene que seguir para que los demás no se
  /// queden congelados.
  final bool seguirEnFondo;
  async.Timer? _relojFondo;
  DateTime? _ultimoFondo;
  late final TerrainComponent _terrain;
  late final ShotCamera _shotCamera;
  ProjectileComponent? _proyectiles;
  double _tickAccumulator = 0;
  int _seenTerrainVersion = -1;
  int _seenCarves = 0;
  String? _mapaPintado;
  bool _montandoMapa = false;
  bool _repetirSuelo = false;
  bool _detenido = false;
  final List<Component> _fondoViejo = [];

  @override
  Color backgroundColor() => RetroColors.skyTop;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    images.prefix = 'packages/crazy_game/';
    await CargarSello.asegurar();
    final mapaInicial = session.state.mapId;
    await images.loadAll([
      GameAssets.placeholder,
      GameAssets.uiPixel,
      GameAssets.projectile,
      GameAssets.explosion,
      for (final id in CatalogoMobiles.ids) ...[
        GameAssets.mobile(id),
        GameAssets.mobileCoraza(id),
        GameAssets.proyectil(id),
      ],
      GameAssets.satelite,
      GameAssets.rayosGatelite,
      GameAssets.explosionHoja,
      GameAssets.items,
      GameAssets.trozos,
      if (CargarMapa.conocido(mapaInicial)) ...[
        GameAssets.capa(mapaInicial!, 'sky'),
        GameAssets.capa(mapaInicial, 'far'),
      ],
    ]);

    final suelo = CargarMapa.conocido(mapaInicial)
        ? await CargarMapa.suelo(mapaInicial!)
        : null;
    if (suelo != null) {
      _mapaPintado = mapaInicial;
    }

    if (startOnLoad) {
      session.apply(
        StartMatch(
          terreno: suelo?.mascara,
          mapa: mapaInicial,
          semilla: session.state.semilla,
          segundosTurno: session.state.turnLimitSeconds,
        ),
      );
    } else if (suelo != null) {
      _aplicarSuelo(suelo);
    }

    _shotCamera.attach(session.state);

    _terrain = TerrainComponent(
      mask: session.state.terrain,
      suelo: suelo?.pixeles,
    );
    _seenTerrainVersion = session.state.terrainVersion;
    session.addListener(_onSessionChanged);
    if (suelo == null) {
      await _ponerFondoViejo();
    } else {
      await _ponerCapas(mapaInicial!);
    }
    await world.add(_terrain);
    _proyectiles = ProjectileComponent(
      session: session,
      hojas: {
        for (final id in CatalogoMobiles.ids)
          id: [
            for (var i = 0; i < GameAssets.proyectilFrames; i++)
              _sheetSprite(
                GameAssets.proyectil(id),
                frame: i,
                frameSize: GameAssets.proyectilFrame,
              ),
          ],
      },
    );
    await world.addAll([
      for (final player in session.state.players)
        PlayerComponent(
          session: session,
          playerId: player.id,
        ),
      _proyectiles!,
      RayosComponent(session: session),
      ExplosionComponent(
        session: session,
        frames: [
          for (var i = 0; i < GameAssets.explosionHojaFrames; i++)
            _sheetSprite(
              GameAssets.explosionHoja,
              frame: i,
              frameSize: GameAssets.explosionHojaFrame,
            ),
        ],
      ),
      TrozosComponent(
        session: session,
        frames: [
          for (var i = 0; i < GameAssets.trozoFrames; i++)
            _sheetSprite(
              GameAssets.trozos,
              frame: i,
              frameSize: GameAssets.trozoFrame,
            ),
        ],
      ),
      SpeechBubbleComponent(session: session),
      DamageNumberComponent(session: session),
      AimPreviewComponent(session: session),
      MedidorAngulo(session: session),
    ]);
  }

  void _aplicarSuelo(SueloCargado suelo) {
    final actual = session;
    if (actual is LocalGameSession) {
      actual.ponerTerreno(suelo.mascara);
    } else if (actual is SnapshotGameSession) {
      actual.instalarTerreno(suelo.mascara);
    }
  }

  Future<void> _ponerFondoViejo() async {
    final cielo = SkyComponent();
    final agua = WaterComponent();
    final decorado = SceneryComponent();
    _fondoViejo
      ..add(cielo)
      ..add(agua)
      ..add(decorado);
    await world.add(cielo);
    await world.add(agua);
    await world.add(decorado);
    _addClouds();
  }

  Future<void> _ponerCapas(String mapa) async {
    if (!images.containsKey(GameAssets.capa(mapa, 'sky'))) {
      await images.loadAll([
        GameAssets.capa(mapa, 'sky'),
        GameAssets.capa(mapa, 'far'),
      ]);
    }
    for (final pieza in _fondoViejo) {
      pieza.removeFromParent();
    }
    _fondoViejo.clear();
    final cielo = images.fromCache(GameAssets.capa(mapa, 'sky'));
    final lejos = images.fromCache(GameAssets.capa(mapa, 'far'));
    await world.add(
      CapaParallax(
        sprite: Sprite(cielo),
        factor: 0,
        tamano: Vector2(GameConfig.viewWidth.toDouble(), GameConfig.viewHeight.toDouble()),
      ),
    );
    await world.add(
      CapaParallax(
        sprite: Sprite(lejos),
        factor: 0.45,
        tamano: Vector2(lejos.width.toDouble(), lejos.height.toDouble()),
      ),
    );
  }

  Future<void> _montarTarde(String mapa, {bool forzar = false}) async {
    if (_detenido) {
      return;
    }
    if (_montandoMapa) {
      if (forzar) {
        _repetirSuelo = true;
      }
      return;
    }
    if (!forzar && mapa == _mapaPintado) {
      return;
    }
    _montandoMapa = true;
    try {
      final suelo = await CargarMapa.suelo(mapa);
      if (suelo == null || _detenido) {
        return;
      }
      final yaPintado = _mapaPintado == mapa;
      _mapaPintado = mapa;
      _terrain.usarSuelo(suelo.pixeles);
      _aplicarSuelo(suelo);
      if (!yaPintado) {
        await _ponerCapas(mapa);
      }
    } finally {
      _montandoMapa = false;
      if (_repetirSuelo && !_detenido) {
        _repetirSuelo = false;
        await _montarTarde(mapa, forzar: true);
      }
    }
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    if (!seguirEnFondo || _detenido) {
      return;
    }
    final enFondo = state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
    if (enFondo) {
      _arrancarRelojFondo();
    } else {
      _pararRelojFondo();
    }
  }

  void _arrancarRelojFondo() {
    if (_relojFondo != null) {
      return;
    }
    _ultimoFondo = DateTime.now();
    _relojFondo = async.Timer.periodic(const Duration(milliseconds: 16), (_) {
      final ahora = DateTime.now();
      final anterior = _ultimoFondo ?? ahora;
      _ultimoFondo = ahora;
      _avanzar(ahora.difference(anterior));
    });
  }

  /// Avanza la simulación el tiempo real que pasó sin pantalla. Un corte
  /// largo del sistema no se recupera de golpe: como mucho un cuarto de
  /// segundo, para no saltar la partida.
  void _avanzar(Duration transcurrido) {
    var deuda = transcurrido.inMicroseconds / 1000000;
    if (deuda > 0.25) {
      deuda = 0.25;
    }
    while (deuda >= GameConfig.tickDt) {
      session.apply(const Tick());
      deuda -= GameConfig.tickDt;
    }
  }

  /// Lo usa la prueba para comprobar que el reloj sigue sin la pantalla.
  bool get relojFondoActivo => _relojFondo != null;

  void avanzarEnFondo(Duration transcurrido) => _avanzar(transcurrido);

  void _pararRelojFondo() {
    _relojFondo?.cancel();
    _relojFondo = null;
    _ultimoFondo = null;
  }

  /// Corta el bucle y el reloj de fondo al salir. Si siguen vivos, el
  /// teléfono se queda lento aunque la sala ya se haya cerrado.
  void detener() {
    _detenido = true;
    _pararRelojFondo();
    pauseEngine();
  }

  @override
  void update(double dt) {
    if (_detenido) {
      return;
    }
    final frameDt = dt > 0.05 ? 0.05 : dt;
    _tickAccumulator += frameDt;
    while (_tickAccumulator >= GameConfig.tickDt) {
      session.apply(const Tick());
      _tickAccumulator -= GameConfig.tickDt;
    }
    final bala = _proyectiles?.posicionDibujada;
    _shotCamera.update(
      frameDt,
      session.state,
      balaX: bala?.x,
      balaY: bala?.y,
    );
    super.update(dt);
  }

  double get lookZoom => _shotCamera.zoom;

  Vector2 get mirada => camera.viewfinder.position;

  /// Pasa un toque del rectángulo del juego a coordenadas del mundo.
  Vector2 mundoEn(Offset local, Size vista) {
    final zoom = lookZoom == 0 ? 1.0 : lookZoom;
    final ancho = GameConfig.viewWidth / zoom;
    final alto = GameConfig.viewHeight / zoom;
    final nx = vista.width <= 0 ? 0.5 : local.dx / vista.width;
    final ny = vista.height <= 0 ? 0.5 : local.dy / vista.height;
    return Vector2(
      mirada.x - ancho / 2 + nx * ancho,
      mirada.y - alto / 2 + ny * alto,
    );
  }

  void beginUserLook() => _shotCamera.beginUserLook();

  void endUserLook() => _shotCamera.endUserLook();

  void setLookZoom(double zoom) => _shotCamera.setZoom(zoom);

  void panLook(double dx, double dy) => _shotCamera.panBy(dx, dy);

  @override
  void onRemove() {
    detener();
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
    if (_detenido) {
      return;
    }
    final state = session.state;
    final vista = session;
    if (vista is SnapshotGameSession && vista.sueloPendiente) {
      vista.consumirSueloPendiente();
      final mapa = state.mapId;
      if (CargarMapa.conocido(mapa)) {
        _montarTarde(mapa!, forzar: true);
      }
    }
    final mascaraNueva = !identical(_terrain.mask, state.terrain);
    _terrain.useMask(state.terrain);
    if (mascaraNueva) {
      _seenCarves = 0;
    }
    final mapa = state.mapId;
    if (CargarMapa.conocido(mapa) && mapa != _mapaPintado && !_montandoMapa) {
      _montarTarde(mapa!);
    }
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
      CloudComponent(position: Vector2(280, 46), pixelSize: 2.4, speed: 4),
      CloudComponent(position: Vector2(860, 70), pixelSize: 2, speed: 3),
    ]);
  }
}
