import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../design/layout.dart';
import '../game/tools/tool_command.dart';
import '../levels/level_catalog.dart';
import '../levels/level_definition.dart';
import '../progress/level_progress.dart';
import 'storage_notice.dart';

class LevelsScreen extends StatelessWidget {
  const LevelsScreen({
    required this.controller,
    this.level,
    this.catalog,
    super.key,
  }) : assert(level != null || catalog != null);
  final AppController controller;
  final LevelDefinition? level;
  final LevelCatalog? catalog;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final theme = Theme.of(context);
      final campaign = catalog ?? LevelCatalog([level!]);
      final chapterNumbers =
          campaign.levels.map((l) => l.chapter).toSet().toList()..sort();
      final complete = campaign.levels
          .where((l) => controller.progress.completed.contains(l.id))
          .length;
      return Scaffold(
        appBar: AppBar(title: const Text('Levels')),
        body: PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StorageNotice(controller: controller),
              Text(
                'Dein Timing. Dein Weg.',
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: 12),
              Text(
                '$complete von ${campaign.levels.length} Räumen geschafft. Jeder gelöste Raum öffnet den nächsten.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),
              LayoutBuilder(
                builder: (context, constraints) {
                  final twoColumns = constraints.maxWidth >= AppSpace.wide;
                  final width = twoColumns
                      ? (constraints.maxWidth - 24) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: 24,
                    runSpacing: 32,
                    children: [
                      for (final chapter in chapterNumbers)
                        SizedBox(
                          width: width,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                '$chapter · ${LevelCatalog.chapters[(chapter - 1).clamp(0, LevelCatalog.chapters.length - 1)]}',
                                style: theme.textTheme.titleLarge,
                              ),
                              const SizedBox(height: 12),
                              for (final definition in campaign.levels.where(
                                (l) => l.chapter == chapter,
                              )) ...[
                                _LevelRow(
                                  level: definition,
                                  availability: controller.progress
                                      .availability(definition.id),
                                  recommended:
                                      controller.recommendedLevelId ==
                                      definition.id,
                                ),
                                const SizedBox(height: 8),
                              ],
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _LevelRow extends StatelessWidget {
  const _LevelRow({
    required this.level,
    required this.availability,
    required this.recommended,
  });
  final LevelDefinition level;
  final LevelAvailability availability;
  final bool recommended;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locked = availability == LevelAvailability.locked;
    final completed = availability == LevelAvailability.completed;
    final label = locked
        ? 'Gesperrt'
        : completed
        ? 'Abgeschlossen'
        : recommended
        ? 'Als Nächstes'
        : 'Verfügbar';
    return Material(
      color: recommended
          ? theme.colorScheme.primaryContainer
          : theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      child: ListTile(
        key: ValueKey('level-${level.id}'),
        enabled: !locked,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        titleAlignment: ListTileTitleAlignment.top,
        leading: SizedBox(
          width: 32,
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              level.number.toString().padLeft(2, '0'),
              style: theme.textTheme.titleMedium?.copyWith(
                color: locked
                    ? theme.colorScheme.onSurfaceVariant
                    : theme.colorScheme.primary,
              ),
            ),
          ),
        ),
        title: Text(level.title, style: theme.textTheme.titleMedium),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelLarge),
              if (level.challenge.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(level.challenge),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  for (final tool in GameTool.values)
                    if (level.tools[tool]! > 0)
                      Text(
                        '${tool.name.toUpperCase()} ×${level.tools[tool]}',
                        style: theme.textTheme.labelSmall,
                      ),
                ],
              ),
            ],
          ),
        ),
        trailing: Icon(
          locked
              ? Icons.lock_outline_rounded
              : completed
              ? Icons.check_circle_outline_rounded
              : Icons.arrow_forward_rounded,
          color: locked
              ? theme.colorScheme.onSurfaceVariant
              : theme.colorScheme.primary,
        ),
        onTap: locked
            ? null
            : () => Navigator.pushNamed(context, '/game', arguments: level.id),
      ),
    );
  }
}
