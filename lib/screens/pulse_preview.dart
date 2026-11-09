import 'package:flutter/material.dart';

import '../game/engine/scene_renderer.dart';
import '../levels/level_definition.dart';
import '../game/simulation/pulse_simulation.dart';

class PulsePreview extends StatefulWidget {
  const PulsePreview({required this.level, super.key});
  final LevelDefinition level;

  @override
  State<PulsePreview> createState() => _PulsePreviewState();
}

class _PulsePreviewState extends State<PulsePreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.stop();
      _animation.value = 0.38;
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: widget.level.width / widget.level.height,
      child: CustomPaint(
        painter: _PreviewPainter(
          widget.level,
          Theme.of(context).colorScheme,
          _animation,
          MediaQuery.textScalerOf(context),
          Theme.of(context).textTheme.labelMedium!,
        ),
      ),
    ),
  );
}

class _PreviewPainter extends CustomPainter {
  _PreviewPainter(
    this.level,
    this.colors,
    this.animation,
    this.textScaler,
    this.annotationStyle,
  ) : super(repaint: animation);
  final LevelDefinition level;
  final ColorScheme colors;
  final Animation<double> animation;
  final TextScaler textScaler;
  final TextStyle annotationStyle;

  @override
  void paint(Canvas canvas, Size size) =>
      SceneRenderer(
        level,
        colors,
        textScaler: textScaler,
        annotationStyle: annotationStyle,
      ).paint(
        canvas,
        size,
        pulse: level.pointAtDistance(
          (level.totalDistance * animation.value).floor(),
        ),
        objects: {
          for (final object in level.objects)
            object.id: const ObjectState(motionTick: 89, pauseTicks: 120),
        },
      );

  @override
  bool shouldRepaint(_PreviewPainter oldDelegate) =>
      oldDelegate.colors != colors ||
      oldDelegate.level != level ||
      oldDelegate.textScaler != textScaler ||
      oldDelegate.annotationStyle != annotationStyle;
}
