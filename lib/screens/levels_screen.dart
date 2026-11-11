import 'dart:async';

import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../app/app_navigation.dart';
import '../design/layout.dart';
import '../game/tools/tool_command.dart';
import '../levels/level_catalog.dart';
import '../levels/level_definition.dart';
import '../modes/generation_service.dart';
import '../modes/mode_controller.dart';
import '../progress/level_progress.dart';
import 'mode_widgets.dart';
import 'storage_notice.dart';

class LevelsScreen extends StatefulWidget {
  const LevelsScreen({
    required this.controller,
    this.level,
    this.catalog,
    this.modeController,
    this.initialInfinite = false,
    this.navigation,
    super.key,
  }) : assert(level != null || catalog != null);
  final AppController controller;
  final LevelDefinition? level;
  final LevelCatalog? catalog;
  final ModeController? modeController;
  final bool initialInfinite;
  final AppNavigation? navigation;

  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen>
    with WidgetsBindingObserver, RouteAware {
  late bool _infiniteSelected = widget.initialInfinite;
  bool _opening = false;
  String? _launchError;
  bool _retryDaily = false;
  int _launchEpoch = 0;
  ModalRoute<void>? _route;
  Timer? _dayRefresh;

  AppController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleDayRefresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of<void>(context);
    if (route != _route) {
      widget.navigation?.unsubscribe(this);
      _route = route;
      if (route != null) widget.navigation?.subscribe(this, route);
    }
  }

  @override
  void didPushNext() => _launchEpoch++;

  @override
  void didPop() => _launchEpoch++;

  void _scheduleDayRefresh() {
    _dayRefresh?.cancel();
    final delay = widget.modeController?.untilNextDaily;
    if (delay == null) return;
    _dayRefresh = Timer(delay, () {
      if (!mounted) return;
      setState(() {});
      _scheduleDayRefresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.navigation?.unsubscribe(this);
    _dayRefresh?.cancel();
    _launchEpoch++;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
      _scheduleDayRefresh();
    } else {
      _dayRefresh?.cancel();
    }
  }

  Future<void> _open({bool daily = false}) async {
    final modes = widget.modeController;
    if (modes == null || _opening || modes.busy) return;
    final epoch = ++_launchEpoch;
    setState(() {
      _opening = true;
      _launchError = null;
      _retryDaily = daily;
    });
    try {
      if (!modes.initialized) await modes.initialize();
      final run = daily ? await modes.openDaily() : await modes.openInfinite();
      if (!mounted || epoch != _launchEpoch || _route?.isCurrent != true) {
        return;
      }
      if (run != null) {
        unawaited(
          Navigator.pushNamed(context, '/generated-game', arguments: run),
        );
      }
    } on Object {
      if (mounted) {
        setState(
          () => _launchError =
              'Die Aufgabe konnte nicht geladen werden. Bitte versuche es erneut.',
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([controller, widget.modeController]),
    builder: (context, _) {
      final theme = Theme.of(context);
      final campaign = widget.catalog ?? LevelCatalog([widget.level!]);
      final modes = widget.modeController;
      final busy = _opening || (modes?.busy ?? false);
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
              if (modes != null) ...[
                ModeStorageNotice(controller: modes),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    minimumSize: const Size(48, 52),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 16,
                    ),
                  ),
                  segments: const [
                    ButtonSegment(value: false, label: Text('STORY')),
                    ButtonSegment(value: true, label: Text('INFINITE')),
                  ],
                  selected: {_infiniteSelected},
                  onSelectionChanged: (selection) =>
                      setState(() => _infiniteSelected = selection.single),
                ),
                const SizedBox(height: 24),
                if (busy) const ModeLoading(),
                if (_launchError != null || modes.error != null) ...[
                  ModeMessage(
                    message: _launchError ?? modes.error!,
                    onRetry: busy
                        ? null
                        : () => unawaited(_open(daily: _retryDaily)),
                  ),
                  const SizedBox(height: 24),
                ],
                DailyChallengeCard(
                  daily: modes.daily,
                  onOpen: busy ? null : () => unawaited(_open(daily: true)),
                ),
                const SizedBox(height: 32),
                if (_infiniteSelected)
                  _infinite(context, modes, busy)
                else
                  ..._story(theme, campaign, chapterNumbers, complete),
              ] else
                ..._story(theme, campaign, chapterNumbers, complete),
            ],
          ),
        ),
      );
    },
  );

  Widget _infinite(BuildContext context, ModeController modes, bool busy) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Raum für Raum.', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 12),
        Text(
          'Neue Timing-Rätsel. Jeder gelöste Raum öffnet den nächsten.',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        Text(
          '${modes.infiniteCompleted.length} geschafft · Level ${modes.infiniteUnlocked} bereit',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          GenerationService.difficultyForIndex(modes.infiniteUnlocked).label,
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          key: const ValueKey('open-infinite'),
          onPressed: busy ? null : () => unawaited(_open()),
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(
            'LEVEL ${modes.infiniteUnlocked} SPIELEN',
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const ValueKey('open-infinite-history'),
          onPressed: busy || modes.infiniteHistory.isEmpty
              ? null
              : () => Navigator.pushNamed(context, '/infinite-history'),
          icon: const Icon(Icons.history_rounded),
          label: const Text('BISHERIGE LEVELS', textAlign: TextAlign.center),
        ),
      ],
    );
  }

  List<Widget> _story(
    ThemeData theme,
    LevelCatalog campaign,
    List<int> chapterNumbers,
    int complete,
  ) => [
    Text('Dein Timing. Dein Weg.', style: theme.textTheme.headlineLarge),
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
                        availability: controller.progress.availability(
                          definition.id,
                        ),
                        recommended:
                            controller.recommendedLevelId == definition.id,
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
  ];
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
