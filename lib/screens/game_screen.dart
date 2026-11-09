import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../game/engine/dead_button_game.dart';
import '../game/engine/game_session.dart';
import '../game/engine/scene_renderer.dart';
import '../game/simulation/pulse_simulation.dart';
import '../levels/level_definition.dart';
import 'storage_notice.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({required this.controller, required this.level, super.key});
  final AppController controller;
  final LevelDefinition level;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final GameSession _session;
  late final Listenable _changes;
  DeadButtonGame? _game;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session = GameSession(
      level: widget.level,
      onWon: () => unawaited(widget.controller.completeLevel(widget.level.id)),
      onFeedback: (event) => unawaited(widget.controller.feedback.emit(event)),
    );
    _changes = Listenable.merge([_session, widget.controller]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final colors = Theme.of(context).colorScheme;
    _game ??= DeadButtonGame(session: _session, colors: colors);
    _game!.renderer = SceneRenderer(widget.level, colors);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _session.suspend();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _game?.pauseEngine();
    _session.dispose();
    super.dispose();
  }

  void _showHelp() {
    _session.suspend();
    unawaited(
      showDialog<void>(
        context: context,
        animationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : null,
        builder: (context) => AlertDialog(
          title: const Text('Mach Platz für PULSE.'),
          content: const SingleChildScrollView(
            child: Text(
              'PULSE folgt der Linie vom kleinen Startring zum großen türkisen Zielring. '
              'Warte, bis die Barriere unter dem Weg steht. Drücke dann PAUSE: '
              'Die Barriere hält an, PULSE bewegt sich weiter.\n\n'
              'FREIGEBEN bewegt die Barriere wieder. Mit Neustart beginnst du von vorn.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('VERSTANDEN'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) {
      final theme = Theme.of(context);
      final state = _session.state;
      final running =
          state.status == SimulationStatus.running && !_session.suspended;
      final statusLabel = _session.suspended
          ? 'Spiel pausiert'
          : switch (state.status) {
              SimulationStatus.ready => 'Bereit',
              SimulationStatus.running => 'PULSE läuft',
              SimulationStatus.won => 'Ziel erreicht',
              SimulationStatus.lost => 'Kollision',
            };
      final actionLabel = _session.suspended
          ? 'FORTSETZEN'
          : running
          ? (state.barrierFrozen ? 'FREIGEBEN' : 'PAUSE')
          : state.status == SimulationStatus.ready
          ? 'STARTEN'
          : 'NOCH EINMAL';
      final message = switch (state.status) {
        SimulationStatus.won => 'Gut getimt. PULSE ist sicher angekommen.',
        SimulationStatus.lost =>
          'Der Weg war blockiert. Halte die Barriere unter dem Weg an.',
        _ =>
          _session.suspended
              ? 'Dein Lauf wartet auf dich.'
              : 'PAUSE hält nur die Barriere an.',
      };
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.level.title),
          actions: [
            IconButton(
              tooltip: 'Spielanleitung',
              onPressed: _showHelp,
              icon: const Icon(Icons.help_outline_rounded),
            ),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Column(
                  children: [
                    // Header scrolling never moves the active scene or its timing control.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: constraints.maxHeight * 0.34,
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            StorageNotice(controller: widget.controller),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                statusLabel,
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              message,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Center(
                          child: AspectRatio(
                            key: const ValueKey('game-scene'),
                            aspectRatio:
                                widget.level.width / widget.level.height,
                            child: Semantics(
                              label:
                                  'PULSE folgt dem Weg vom kleinen Startring zum großen Zielring. $statusLabel.',
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: GameWidget(game: _game!),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: Material(
          color: theme.colorScheme.surfaceContainerLow,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              key: const ValueKey('primary-game-action'),
                              onPressed: running
                                  ? _session.toggleBarrier
                                  : _session.startOrResume,
                              icon: Icon(
                                running && !state.barrierFrozen
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              label: Text(actionLabel),
                            ),
                          ),
                          const SizedBox(width: 12),
                          IconButton.filledTonal(
                            tooltip: 'Neustart',
                            onPressed: _session.restart,
                            icon: const Icon(Icons.restart_alt_rounded),
                          ),
                        ],
                      ),
                      if (state.status == SimulationStatus.won)
                        TextButton(
                          onPressed: () =>
                              Navigator.popAndPushNamed(context, '/levels'),
                          child: const Text('ZUR LEVELAUSWAHL'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
