import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../design/layout.dart';
import '../levels/level_definition.dart';
import 'pulse_preview.dart';
import 'storage_notice.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.controller, required this.level, super.key});
  final AppController controller;
  final LevelDefinition level;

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
                      Text('DEAD BUTTON', style: theme.textTheme.displayLarge),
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
                        'PULSE kennt den Weg.\nDu veränderst die Regeln.',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  );
                  const actions = _Actions();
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
                        Expanded(flex: 6, child: PulsePreview(level: level)),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      introduction,
                      const SizedBox(height: 24),
                      PulsePreview(level: level),
                      const SizedBox(height: 24),
                      actions,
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
  const _Actions();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton.icon(
        onPressed: () => Navigator.pushNamed(context, '/game'),
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text('SPIELEN'),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: () => Navigator.pushNamed(context, '/levels'),
        icon: const Icon(Icons.grid_view_rounded),
        label: const Text('LEVELS'),
      ),
      const SizedBox(height: 8),
      TextButton.icon(
        onPressed: () => Navigator.pushNamed(context, '/settings'),
        icon: const Icon(Icons.tune_rounded),
        label: const Text('EINSTELLUNGEN'),
      ),
    ],
  );
}
