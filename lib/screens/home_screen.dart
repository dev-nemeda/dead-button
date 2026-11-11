import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../design/layout.dart';
import '../levels/level_definition.dart';
import '../modes/mode_controller.dart';
import 'pulse_preview.dart';
import 'storage_notice.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.controller,
    required this.level,
    this.modeController,
    super.key,
  });
  final AppController controller;
  final LevelDefinition level;
  final ModeController? modeController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: PageBody(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StorageNotice(controller: controller),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final introduction = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.radio_button_checked,
                        size: 36,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 32),
                      Text(
                        'DEAD BUTTON',
                        style: constraints.maxWidth < AppSpace.wide
                            ? theme.textTheme.headlineLarge
                            : theme.textTheme.displayLarge,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'THE UI IS THE GAME.',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          letterSpacing: 1.8,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'PULSE kennt den Weg.\nDu machst den Raum frei.',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  );
                  final actions = _Actions(
                    controller: controller,
                    hasModes: modeController != null,
                  );
                  if (constraints.maxWidth >= AppSpace.wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              introduction,
                              const SizedBox(height: 40),
                              actions,
                            ],
                          ),
                        ),
                        const SizedBox(width: 48),
                        Expanded(
                          flex: 6,
                          child: SizedBox(
                            height: 480,
                            child: Center(child: PulsePreview(level: level)),
                          ),
                        ),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      introduction,
                      const SizedBox(height: 24),
                      actions,
                      const SizedBox(height: 32),
                      SizedBox(
                        height: 320,
                        child: Center(child: PulsePreview(level: level)),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 40),
              Text(
                'OFFLINE. IMMER.',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.controller, required this.hasModes});
  final AppController controller;
  final bool hasModes;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton.icon(
        onPressed: () => Navigator.pushNamed(
          context,
          '/game',
          arguments: controller.recommendedLevelId,
        ),
        icon: const Icon(Icons.play_arrow_rounded),
        label: Text(
          controller.runForLevel(controller.recommendedLevelId) == null
              ? 'SPIELEN'
              : 'FORTSETZEN',
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'Level ${(controller.levelOrder.indexOf(controller.recommendedLevelId) + 1).toString().padLeft(2, '0')} · ${controller.progress.completed.length} von ${controller.levelOrder.length} geschafft',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: () => Navigator.pushNamed(context, '/levels'),
        icon: const Icon(Icons.grid_view_rounded),
        label: const Text('LEVELS'),
      ),
      if (hasModes) ...[
        const SizedBox(height: 8),
        Text(
          'STORY · INFINITE · DAILY',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
      const SizedBox(height: 8),
      TextButton.icon(
        onPressed: () => Navigator.pushNamed(context, '/settings'),
        icon: const Icon(Icons.tune_rounded),
        label: const Text('EINSTELLUNGEN'),
      ),
    ],
  );
}
