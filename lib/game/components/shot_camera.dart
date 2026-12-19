import 'dart:math' as math;

import 'package:flame/components.dart';

import '../config/game_config.dart';
import '../core/aim/shot_camera_aim.dart';
import '../core/models/game_state.dart';
import '../core/models/player_state.dart';
import '../core/models/turn_phase.dart';

/// Sigue al turno, admite arrastre/zoom táctil y tiembla al explotar.
class ShotCamera {
  ShotCamera(this.camera);

  final CameraComponent camera;
  final math.Random _rng = math.Random();

  final Vector2 _pos = Vector2(ShotCameraAim.minX(), ShotCameraAim.minY());
  final Vector2 pan = Vector2.zero();
  double zoom = ShotCameraAim.zoom;
  int _mundoAncho = GameConfig.worldWidth;
  int _mundoAlto = GameConfig.worldHeight;
  double _shakeLeft = 0;
  bool _wasExploding = false;
  bool _userLook = false;
  PlayerId? _followId;

  void attach(GameState state) {
    _mundoAncho = state.terrain.width;
    _mundoAlto = state.terrain.height;
    final target = ShotCameraAim.lookTarget(state);
    _pos.setValues(target.x, target.y);
    _followId = state.activePlayerId;
    _apply();
  }

  void beginUserLook() => _userLook = true;

  void endUserLook() => _userLook = false;

  void setZoom(double value) {
    zoom = value.clamp(GameConfig.minZoom, GameConfig.maxZoom);
  }

  void panBy(double dx, double dy) {
    pan.x += dx;
    pan.y += dy;
  }

  void update(
    double dt,
    GameState state, {
    double? balaX,
    double? balaY,
  }) {
    if (state.phase == TurnPhase.idleTurn &&
        _followId != state.activePlayerId) {
      pan.setZero();
    }
    _followId = state.activePlayerId;
    _mundoAncho = state.terrain.width;
    _mundoAlto = state.terrain.height;

    final look = ShotCameraAim.lookTarget(state, balaX: balaX, balaY: balaY);
    final targetX = look.x + pan.x;
    final targetY = look.y + pan.y;
    final t = _userLook
        ? 1.0
        : (ShotCameraAim.lerpPerSecond * dt).clamp(0.0, 1.0);
    _pos.x += (targetX - _pos.x) * t;
    _pos.y += (targetY - _pos.y) * t;

    final exploding = state.phase == TurnPhase.explosion;
    if (exploding && !_wasExploding) {
      _shakeLeft = ShotCameraAim.shakeSeconds;
    }
    _wasExploding = exploding;
    _apply(dt);
  }

  void _apply([double dt = 0]) {
    var ox = 0.0;
    var oy = 0.0;
    if (_shakeLeft > 0) {
      _shakeLeft = (_shakeLeft - dt).clamp(0.0, ShotCameraAim.shakeSeconds);
      final falloff = _shakeLeft / ShotCameraAim.shakeSeconds;
      ox = (_rng.nextDouble() * 2 - 1) * ShotCameraAim.shakePixels * falloff;
      oy = (_rng.nextDouble() * 2 - 1) * ShotCameraAim.shakePixels * falloff;
    }

    camera.viewfinder.zoom = zoom;
    camera.viewfinder.position = Vector2(
      ShotCameraAim.clampX(_pos.x + ox, zoom, _mundoAncho),
      ShotCameraAim.clampY(_pos.y + oy, zoom, _mundoAlto),
    );
  }
}
