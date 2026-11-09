import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'game_session.dart';
import 'scene_renderer.dart';

final class DeadButtonGame extends FlameGame {
  DeadButtonGame({required this.session, required ColorScheme colors})
    : renderer = SceneRenderer(session.simulation.level, colors);

  final GameSession session;
  SceneRenderer renderer;

  @override
  Color backgroundColor() => renderer.colors.surface;

  @override
  void update(double dt) {
    super.update(dt);
    session.advance(dt);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final state = session.state;
    renderer.paint(
      canvas,
      Size(size.x, size.y),
      pulse: state.pulse,
      barrierTick: state.barrierTick,
      frozen: state.barrierFrozen,
      status: state.status,
    );
  }
}
