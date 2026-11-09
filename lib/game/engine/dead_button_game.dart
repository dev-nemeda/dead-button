import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'game_session.dart';
import 'scene_renderer.dart';

final class DeadButtonGame extends FlameGame {
  DeadButtonGame({
    required this.session,
    required ColorScheme colors,
    TextScaler textScaler = TextScaler.noScaling,
    TextStyle? annotationStyle,
  }) : renderer = SceneRenderer(
         session.simulation.level,
         colors,
         textScaler: textScaler,
         annotationStyle:
             annotationStyle ??
             const TextStyle(
               fontFamily: 'Roboto',
               fontSize: 12,
               fontWeight: FontWeight.w500,
             ),
       );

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
      objects: state.objects,
      tick: state.tick,
      selectedTool: session.selectedTool,
      status: state.status,
    );
  }
}
