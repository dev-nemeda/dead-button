import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../design/layout.dart';
import '../levels/level_definition.dart';
import '../progress/level_progress.dart';
import 'storage_notice.dart';

class LevelsScreen extends StatelessWidget {
  const LevelsScreen({
    required this.controller,
    required this.level,
    super.key,
  });
  final AppController controller;
  final LevelDefinition level;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Levels')),
      body: PageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StorageNotice(controller: controller),
            Text(
              'Dein Timing. Dein Weg.',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 12),
            Text(
              'Eine Testszene. Eine neue Art zu spielen.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 32),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 900
                    ? 3
                    : constraints.maxWidth >= 580
                    ? 2
                    : 1;
                final width =
                    (constraints.maxWidth - (columns - 1) * 16) / columns;
                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: width,
                      child: _LevelCard(
                        title: level.title,
                        description:
                            'Halte die Barriere. Lass PULSE passieren.',
                        availability: controller.progress.availability(
                          level.id,
                        ),
                        onTap: () => Navigator.pushNamed(context, '/game'),
                      ),
                    ),
                    for (final title in ['Zeitversatz', 'Rückkopplung'])
                      SizedBox(
                        width: width,
                        child: _LevelCard(
                          title: title,
                          description:
                              'Neue Werkzeuge und Räume folgen in Phase 2.',
                          availability: controller.progress.availability(
                            title,
                            implemented: false,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.title,
    required this.description,
    required this.availability,
    this.onTap,
  });
  final String title;
  final String description;
  final LevelAvailability availability;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locked = availability == LevelAvailability.locked;
    final completed = availability == LevelAvailability.completed;
    final icon = locked
        ? Icons.lock_outline_rounded
        : completed
        ? Icons.check_circle_outline_rounded
        : Icons.play_circle_outline_rounded;
    final label = locked
        ? 'Gesperrt · Phase 2'
        : completed
        ? 'Abgeschlossen'
        : 'Verfügbar · Testszene';
    return Semantics(
      enabled: !locked,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: locked ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  icon,
                  size: 32,
                  color: locked
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.primary,
                ),
                const SizedBox(height: 24),
                Text(title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: locked
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
