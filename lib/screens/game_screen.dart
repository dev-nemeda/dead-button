import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../app/app_navigation.dart';
import '../game/engine/dead_button_game.dart';
import '../game/engine/game_session.dart';
import '../game/engine/scene_renderer.dart';
import '../game/simulation/pulse_simulation.dart';
import '../game/tools/tool_command.dart';
import '../levels/level_catalog.dart';
import '../levels/level_definition.dart';
import '../modes/mode_controller.dart';
import '../settings/app_settings.dart';
import 'mode_widgets.dart';
import 'storage_notice.dart';

String _toolLabel(GameTool tool) => tool.name.toUpperCase();
IconData _toolIcon(GameTool tool) => switch (tool) {
  GameTool.pause => Icons.pause_rounded,
  GameTool.rewind => Icons.fast_rewind_rounded,
  GameTool.reset => Icons.restart_alt_rounded,
};
String _toolDescription(GameTool tool) => switch (tool) {
  GameTool.pause =>
    'Hält ein Objekt für 3 Spielsekunden an. PULSE läuft weiter.',
  GameTool.rewind =>
    'Versetzt ein Objekt bis zu 2 Spielsekunden in seine echte Vergangenheit.',
  GameTool.reset => 'Versetzt nur dieses Objekt an seinen Anfang.',
};

class GameScreen extends StatefulWidget {
  const GameScreen({
    required this.controller,
    required this.level,
    this.catalog,
    this.modeController,
    this.generatedRun,
    this.navigation,
    super.key,
  }) : assert(generatedRun == null || modeController != null);
  final AppController controller;
  final LevelDefinition level;
  final LevelCatalog? catalog;
  final ModeController? modeController;
  final GeneratedRun? generatedRun;
  final AppNavigation? navigation;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with WidgetsBindingObserver, RouteAware {
  late final GameSession _session;
  late final Listenable _changes;
  DeadButtonGame? _game;
  Widget? _gameWidget;
  final GlobalKey _sceneKey = GlobalKey();
  final Map<String, Offset> _touchPositions = {};
  Future<void>? _completion;
  bool _openingNext = false;
  bool _nextRequested = false;
  String? _nextError;
  int _navigationEpoch = 0;
  ModalRoute<void>? _route;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final runToken = widget.controller.runToken;
    final generated = widget.generatedRun;
    final modes = widget.modeController;
    _session = GameSession(
      level: widget.level,
      startCountdown: const Duration(seconds: 3),
      playbackRate: widget.controller.settings.tempo.factor,
      snapshot: generated == null
          ? widget.controller.runForLevel(widget.level.id)
          : modes!.snapshotFor(generated),
      onSnapshot: (snapshot) {
        if (generated == null) {
          unawaited(widget.controller.saveRun(snapshot, runToken: runToken));
        } else {
          modes!.saveRun(generated, snapshot);
        }
      },
      onWon: () {
        if (generated == null) {
          unawaited(
            widget.controller.completeLevel(
              widget.level.id,
              runToken: runToken,
            ),
          );
        } else {
          _completion = modes!.complete(generated);
          unawaited(_completion);
        }
      },
      onAttempt: generated == null
          ? null
          : () => modes!.recordAttempt(generated),
      onFeedback: (event) => unawaited(widget.controller.feedback.emit(event)),
    );
    _changes = Listenable.merge([_session, widget.controller, modes]);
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textScaler = MediaQuery.textScalerOf(context);
    final annotationStyle = theme.textTheme.labelMedium!;
    _game ??= DeadButtonGame(
      session: _session,
      colors: colors,
      textScaler: textScaler,
      annotationStyle: annotationStyle,
    );
    _game!.renderer = SceneRenderer(
      widget.level,
      colors,
      reduceMotion: MediaQuery.disableAnimationsOf(context),
      textScaler: textScaler,
      annotationStyle: annotationStyle,
    );
    _gameWidget ??= GameWidget<DeadButtonGame>(game: _game!);
  }

  @override
  void didPushNext() {
    _navigationEpoch++;
    _session.suspend();
  }

  @override
  void didPop() {
    _navigationEpoch++;
    _session.suspend();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _session.suspend();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.navigation?.unsubscribe(this);
    _navigationEpoch++;
    _session.suspend();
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
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.generatedRun case final run?) ...[
                  Text(
                    '${run.challenge.difficulty.label} · Seed ${run.challenge.seed} · ${run.challenge.generatorVersion}',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  widget.level.intro.isEmpty
                      ? 'PULSE folgt der Linie vom Startring zum Ziel. Verändere einzelne Objekte, damit der Weg frei bleibt.'
                      : widget.level.intro,
                ),
                const SizedBox(height: 16),
                const Text(
                  'PULSE startet nach einem Countdown. Tippe ein Werkzeug an: Die Spielzeit steht still, während du ein Objekt wählst. Du kannst das Werkzeug auch direkt auf ein Objekt ziehen. Die Zahl zeigt deine verbleibenden Einsätze.',
                ),
                for (final tool in GameTool.values) ...[
                  const SizedBox(height: 16),
                  Text(
                    _toolLabel(tool),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(_toolDescription(tool)),
                ],
                const SizedBox(height: 16),
                const Text(
                  'Solange PAUSE wirkt, nimmt dieses Objekt kein weiteres Werkzeug an. Ungültige Aktionen kosten keinen Einsatz. ANHALTEN pausiert den ganzen Lauf.',
                ),
              ],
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

  String get _statusLabel => _session.isCountingDown
      ? 'Start in ${_session.countdownSeconds} …'
      : _session.selectedTool != null
      ? 'Ziel wählen · Zeit steht'
      : _session.suspended
      ? 'Spiel pausiert'
      : switch (_session.state.status) {
          SimulationStatus.ready => 'Bereit',
          SimulationStatus.running => 'PULSE läuft',
          SimulationStatus.won =>
            widget.generatedRun?.mode == GeneratedMode.daily
                ? 'Tagesaufgabe geschafft'
                : 'Ziel erreicht',
          SimulationStatus.lost => 'Kollision',
        };

  String get _message {
    if (_session.isCountingDown) {
      return 'Mach dich bereit. ABBRECHEN stoppt den Countdown.';
    }
    if (_session.message != null) return _session.message!;
    if (_session.restorationNotice != null) return _session.restorationNotice!;
    if (_session.suspended) return 'Dein Lauf wartet. Setze ihn bewusst fort.';
    return switch (_session.state.status) {
      SimulationStatus.ready =>
        widget.level.intro.isEmpty
            ? 'Starte PULSE. Wähle dann Werkzeug und Objekt.'
            : widget.level.intro,
      SimulationStatus.running =>
        _session.selectedTool == null
            ? 'Werkzeug wählen, dann Objekt.'
            : '${_toolLabel(_session.selectedTool!)}: Wähle in Ruhe ein Objekt. Erneut antippen hebt die Auswahl auf.',
      SimulationStatus.won =>
        widget.generatedRun?.mode == GeneratedMode.daily
            ? 'Morgen wartet die nächste Aufgabe. Du kannst diesen Raum erneut spielen.'
            : _hasNextRoom
            ? 'Gut getimt. Der nächste Raum wartet.'
            : 'Raum geschafft. Wähle LEVELS oder spiele erneut.',
      SimulationStatus.lost =>
        'Weg blockiert. Versuche einen anderen Zeitpunkt.',
    };
  }

  String get _title {
    final run = widget.generatedRun;
    if (run == null) {
      return '${widget.level.number.toString().padLeft(2, '0')} · ${widget.level.title}';
    }
    return run.mode == GeneratedMode.infinite
        ? 'INFINITE ${run.index} · ${run.challenge.difficulty.label}'
        : 'DAILY · ${run.date}';
  }

  bool get _hasNextRoom =>
      widget.generatedRun?.mode == GeneratedMode.infinite ||
      (widget.generatedRun == null &&
          widget.catalog?.after(widget.level.id) != null);

  Future<void> _nextGenerated() async {
    final run = widget.generatedRun;
    final modes = widget.modeController;
    if (run == null || modes == null || _openingNext || modes.busy) return;
    final epoch = ++_navigationEpoch;
    final retry = _nextRequested;
    setState(() {
      _openingNext = true;
      _nextRequested = true;
      _nextError = null;
    });
    try {
      await _completion;
      final next = retry
          ? await modes.openInfinite(run.index! + 1)
          : await modes.next(run);
      if (!mounted || epoch != _navigationEpoch || _route?.isCurrent != true) {
        return;
      }
      if (next != null) {
        unawaited(
          Navigator.popAndPushNamed(
            context,
            '/generated-game',
            arguments: next,
          ),
        );
      } else {
        setState(
          () => _nextError =
              modes.error ??
              'Der nächste Raum konnte nicht geladen werden. Bitte versuche es erneut.',
        );
      }
    } on Object {
      if (mounted) {
        setState(
          () => _nextError =
              'Der nächste Raum konnte nicht geladen werden. Bitte versuche es erneut.',
        );
      }
    } finally {
      if (mounted) setState(() => _openingNext = false);
    }
  }

  void _showLevels() {
    _navigationEpoch++;
    _session.suspend();
    final navigation = widget.navigation;
    if (navigation != null) {
      navigation.showLevels(context);
    } else {
      unawaited(Navigator.popAndPushNamed(context, '/levels'));
    }
  }

  void _continueAfterWin() {
    if (widget.generatedRun?.mode == GeneratedMode.infinite) {
      unawaited(_nextGenerated());
      return;
    }
    final next = widget.catalog?.after(widget.level.id);
    if (widget.generatedRun != null || next == null) {
      _showLevels();
    } else {
      unawaited(
        Navigator.popAndPushNamed(context, '/game', arguments: next.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) {
      final theme = Theme.of(context);
      return PopScope(
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) _session.suspend();
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(_title, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: 'Spielanleitung',
                onPressed: _showHelp,
                icon: const Icon(Icons.help_outline_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final sideControls =
                    constraints.maxWidth > constraints.maxHeight * 1.35 &&
                    constraints.maxWidth >= 500;
                final stage = Column(
                  children: [
                    _status(theme, compact: constraints.maxHeight < 500),
                    Expanded(child: _stage()),
                  ],
                );
                final controls = _controls(theme);
                if (sideControls) {
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: stage),
                          SizedBox(
                            width: math.min(360, constraints.maxWidth * 0.60),
                            child: SingleChildScrollView(child: controls),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    Expanded(child: stage),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: constraints.maxHeight * 0.55,
                      ),
                      child: SingleChildScrollView(child: controls),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
    },
  );

  Widget _status(ThemeData theme, {required bool compact}) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: compact ? 64 : 112),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.generatedRun == null)
            StorageNotice(controller: widget.controller)
          else
            ModeStorageNotice(controller: widget.modeController!),
          Semantics(
            liveRegion: true,
            child: Text(
              _statusLabel,
              style: theme.textTheme.titleMedium?.copyWith(
                color: _session.state.status == SimulationStatus.lost
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary,
              ),
            ),
          ),
          if (widget.generatedRun != null && !compact)
            Text(
              widget.generatedRun!.challenge.difficulty.label,
              style: theme.textTheme.labelSmall,
            ),
          if (!compact || _session.message != null || _session.suspended)
            Semantics(
              liveRegion: _session.message != null,
              child: Text(_message, style: theme.textTheme.bodySmall),
            ),
        ],
      ),
    ),
  );

  Widget _stage() => Padding(
    padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final scale = math.min(
          constraints.maxWidth / widget.level.width,
          constraints.maxHeight / widget.level.height,
        );
        final size = Size(
          widget.level.width * scale,
          widget.level.height * scale,
        );
        return Center(
          child: SizedBox(
            key: const ValueKey('game-scene'),
            width: size.width,
            height: size.height,
            child: Stack(
              key: _sceneKey,
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Semantics(
                    label:
                        'PULSE folgt dem Weg vom Startring zum Ziel. $_statusLabel.',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: _gameWidget!,
                    ),
                  ),
                ),
                if (_session.isCountingDown)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Center(
                        child: Material(
                          color: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerHigh,
                          shape: const CircleBorder(),
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              '${_session.countdownSeconds}',
                              style: Theme.of(context).textTheme.displayMedium
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _session.frame,
                    builder: (context, child) {
                      final viewport = SceneViewport(widget.level, size);
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (final object in widget.level.objects)
                            _target(
                              object,
                              viewport.targetRect(
                                object,
                                _session.state.objects[object.id]!,
                                size,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  void _applyAt(GameTool tool, Offset globalPosition, String fallbackId) {
    final box = _sceneKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      _session.applyTool(tool, fallbackId);
      return;
    }
    final point = box.globalToLocal(globalPosition);
    final viewport = SceneViewport(widget.level, box.size);
    final candidates = widget.level.objects.where((object) {
      return viewport
          .targetRect(object, _session.state.objects[object.id]!, box.size)
          .contains(point);
    }).toList();
    // Expanded touch targets can overlap on a small room. Choose the visible
    // object nearest the pointer, independently of the Flutter stacking order.
    double distance(ObjectDefinition object) {
      final rect = viewport.objectRect(
        object,
        _session.state.objects[object.id]!,
      );
      final dx = math.max(
        0.0,
        math.max(rect.left - point.dx, point.dx - rect.right),
      );
      final dy = math.max(
        0.0,
        math.max(rect.top - point.dy, point.dy - rect.bottom),
      );
      return dx * dx + dy * dy;
    }

    candidates.sort((a, b) => distance(a).compareTo(distance(b)));
    _session.applyTool(tool, candidates.firstOrNull?.id ?? fallbackId);
  }

  Widget _target(ObjectDefinition object, Rect rect) {
    final colors = Theme.of(context).colorScheme;
    final objectState = _session.state.objects[object.id]!;
    final tool = _session.selectedTool;
    final valid = tool != null && _session.canTarget(tool, object.id);
    final frozen = objectState.pauseTicks > 0;
    void apply(GameTool value) => _session.applyTool(value, object.id);
    final action = tool == null ? null : () => apply(tool);
    return Positioned.fromRect(
      rect: rect,
      child: DragTarget<GameTool>(
        onWillAcceptWithDetails: (_) =>
            widget.controller.settings.inputMode == InputMode.hybrid,
        onAcceptWithDetails: (details) =>
            _applyAt(details.data, details.offset, object.id),
        builder: (context, candidates, rejected) => Semantics(
          button: true,
          enabled: _session.isRunning,
          label: 'Objekt ${object.label}',
          value: frozen
              ? 'Eingefroren, ${(objectState.pauseTicks / 60).toStringAsFixed(1)} Spielsekunden'
              : tool == null
              ? 'Werkzeug wählen'
              : valid
              ? 'Geeignet für ${_toolLabel(tool)}'
              : 'Für ${_toolLabel(tool)} gesperrt',
          onTap: action,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: ValueKey('target-${object.id}'),
              borderRadius: BorderRadius.circular(12),
              onTapDown: tool == null
                  ? null
                  : (details) =>
                        _touchPositions[object.id] = details.globalPosition,
              onTapCancel: () => _touchPositions.remove(object.id),
              onTap: tool == null
                  ? null
                  : () {
                      final point = _touchPositions.remove(object.id);
                      if (point == null) {
                        apply(tool);
                      } else {
                        _applyAt(tool, point, object.id);
                      }
                    },
              excludeFromSemantics: true,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: candidates.isNotEmpty
                      ? (valid ? colors.primary : colors.error).withValues(
                          alpha: 0.18,
                        )
                      : null,
                  border: tool == null
                      ? null
                      : Border.all(
                          color: valid ? colors.primary : colors.outline,
                          width: valid ? 2 : 1,
                        ),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (tool != null && !valid)
                      Align(
                        alignment: Alignment.topLeft,
                        child: Icon(
                          Icons.block_rounded,
                          size: 16,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    if (frozen)
                      Align(
                        alignment: Alignment.topRight,
                        child: IgnorePointer(
                          child: Container(
                            key: ValueKey('pause-timer-${object.id}'),
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHigh,
                              shape: BoxShape.circle,
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: CircularProgressIndicator(
                                    value: objectState.pauseTicks / 180,
                                    strokeWidth: 3,
                                    color: colors.secondary,
                                    backgroundColor: colors.outlineVariant,
                                    semanticsLabel: 'PAUSE Restzeit',
                                  ),
                                ),
                                Text(
                                  (objectState.pauseTicks / 60).toStringAsFixed(
                                    1,
                                  ),
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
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
      ),
    );
  }

  Widget _controls(ThemeData theme) {
    final state = _session.state;
    final terminal =
        state.status == SimulationStatus.won ||
        state.status == SimulationStatus.lost;
    final generated = widget.generatedRun;
    final modes = widget.modeController;
    final nextBusy = _openingNext || (modes?.busy ?? false);
    final won = state.status == SimulationStatus.won;
    final hasNext = _hasNextRoom;
    final label = won
        ? hasNext
              ? 'WEITER'
              : 'LEVELS'
        : _session.isCountingDown
        ? 'ABBRECHEN'
        : _session.isRunning
        ? 'ANHALTEN'
        : _session.suspended
        ? 'FORTSETZEN'
        : terminal
        ? 'NEUSTART'
        : 'STARTEN';
    final VoidCallback? primaryAction;
    final IconData primaryIcon;
    if (won) {
      primaryAction = nextBusy ? null : _continueAfterWin;
      primaryIcon = hasNext
          ? Icons.arrow_forward_rounded
          : Icons.grid_view_rounded;
    } else if (_session.isCountingDown) {
      primaryAction = _session.suspend;
      primaryIcon = Icons.close_rounded;
    } else if (_session.isRunning) {
      primaryAction = _session.suspend;
      primaryIcon = Icons.pause_circle_outline_rounded;
    } else {
      primaryAction = _session.startOrResume;
      primaryIcon = Icons.play_arrow_rounded;
    }
    final actionStyle = FilledButton.styleFrom(
      padding: EdgeInsets.symmetric(horizontal: won ? 8 : 12, vertical: 12),
      minimumSize: const Size(48, 48),
    );
    final primaryButton = FilledButton.icon(
      key: const ValueKey('primary-game-action'),
      style: actionStyle,
      onPressed: primaryAction,
      icon: Icon(primaryIcon),
      label: Text(label, textAlign: TextAlign.center),
    );
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (won && hasNext) ...[
                      Expanded(
                        child: FilledButton.tonalIcon(
                          key: const ValueKey('success-levels-action'),
                          style: actionStyle,
                          onPressed: _showLevels,
                          icon: const Icon(Icons.grid_view_rounded),
                          label: const Text(
                            'LEVELS',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: won && !hasNext
                          ? KeyedSubtree(
                              key: const ValueKey('success-levels-action'),
                              child: primaryButton,
                            )
                          : primaryButton,
                    ),
                    if (!won) ...[
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'Neustart',
                        onPressed: nextBusy || _nextRequested
                            ? null
                            : _session.restart,
                        icon: const Icon(Icons.restart_alt_rounded),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                if (!won)
                  Row(
                    children: [
                      for (final tool in GameTool.values) ...[
                        if (tool != GameTool.values.first)
                          const SizedBox(width: 8),
                        Expanded(child: _toolButton(tool)),
                      ],
                    ],
                  ),
                if (won) ...[
                  TextButton.icon(
                    key: const ValueKey('replay-game-action'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: nextBusy || _nextRequested
                        ? null
                        : _session.restart,
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('ERNEUT SPIELEN'),
                  ),
                  if (generated != null) ...[
                    if (nextBusy)
                      const ModeLoading(
                        label: 'Nächster Raum wird vorbereitet …',
                      ),
                    if (_nextError != null)
                      ModeMessage(
                        message: _nextError!,
                        onRetry: nextBusy
                            ? null
                            : () => unawaited(_nextGenerated()),
                      ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _toolButton(GameTool tool) {
    final theme = Theme.of(context);
    final budget = _session.simulation.availableUses(tool);
    final enabled = _session.isRunning && budget > 0;
    final selected = _session.selectedTool == tool;
    final button = OutlinedButton(
      key: ValueKey('tool-${tool.name}'),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        minimumSize: const Size(48, 48),
        backgroundColor: selected ? theme.colorScheme.secondaryContainer : null,
        foregroundColor: selected
            ? theme.colorScheme.onSecondaryContainer
            : null,
        side: selected
            ? BorderSide(color: theme.colorScheme.secondary, width: 2)
            : null,
      ),
      onPressed: enabled ? () => _session.selectTool(tool) : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_toolIcon(tool), size: 20),
              const SizedBox(width: 4),
              Text(
                '$budget ×',
                key: ValueKey('budget-${tool.name}'),
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
          Text(_toolLabel(tool), style: theme.textTheme.labelSmall),
        ],
      ),
    );
    final tooltip = Tooltip(
      message:
          '${_toolLabel(tool)} · $budget Einsätze. ${_toolDescription(tool)}',
      child: button,
    );
    if (widget.controller.settings.inputMode == InputMode.tapOnly || !enabled) {
      return tooltip;
    }
    return Draggable<GameTool>(
      data: tool,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      maxSimultaneousDrags: 1,
      onDragStarted: () {
        if (_session.selectedTool != tool) _session.selectTool(tool);
      },
      onDraggableCanceled: (_, offset) => _session.cancelTool(
        reason: 'Kein Objekt gewählt. Kein Einsatz verbraucht.',
      ),
      feedback: Material(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _toolIcon(tool),
                color: theme.colorScheme.onSecondaryContainer,
              ),
              const SizedBox(width: 8),
              Text(
                _toolLabel(tool),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.45, child: tooltip),
      child: tooltip,
    );
  }
}
