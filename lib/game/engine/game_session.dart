import 'package:flutter/foundation.dart';

import '../../audio/feedback_service.dart';
import '../../levels/level_definition.dart';
import '../simulation/fixed_step_clock.dart';
import '../simulation/pulse_simulation.dart';
import '../tools/tool_command.dart';

/// Presentation/lifecycle adapter; all puzzle rules stay in PulseSimulation.
final class GameSession extends ChangeNotifier {
  GameSession({
    required LevelDefinition level,
    required this.onWon,
    required this.onFeedback,
    this.onSnapshot,
    Map<String, dynamic>? snapshot,
  }) : simulation = PulseSimulation(level) {
    if (snapshot != null) {
      try {
        simulation.restoreSnapshot(snapshot);
        suspended = state.status == SimulationStatus.running;
      } on FormatException {
        restorationNotice =
            'Der gespeicherte Lauf ist nicht mehr kompatibel. Starte neu.';
      }
    }
  }

  final PulseSimulation simulation;
  final void Function() onWon;
  final void Function(FeedbackEvent) onFeedback;
  final void Function(Map<String, Object?>)? onSnapshot;
  final FixedStepClock _clock = FixedStepClock();
  final ValueNotifier<int> frame = ValueNotifier(0);
  bool suspended = false;
  GameTool? selectedTool;
  String? message, restorationNotice;
  SimulationState get state => simulation.state;
  bool get isRunning => state.status == SimulationStatus.running && !suspended;

  void checkpoint() => onSnapshot?.call(simulation.exportSnapshot());

  void startOrResume() {
    if (!suspended &&
        (state.status == SimulationStatus.won ||
            state.status == SimulationStatus.lost)) {
      simulation.reset();
    }
    suspended = false;
    selectedTool = null;
    message = null;
    _clock.reset();
    simulation.start();
    notifyListeners();
    checkpoint();
  }

  void restart() {
    simulation.reset();
    _clock.reset();
    suspended = false;
    selectedTool = null;
    message = null;
    restorationNotice = null;
    frame.value = 0;
    notifyListeners();
    checkpoint();
  }

  void suspend() {
    if (state.status == SimulationStatus.running && !suspended) {
      suspended = true;
      selectedTool = null;
      _clock.reset();
      notifyListeners();
    }
    checkpoint();
  }

  void selectTool(GameTool tool) {
    if (!isRunning || simulation.availableUses(tool) <= 0) return;
    selectedTool = selectedTool == tool ? null : tool;
    message = selectedTool == null ? null : 'Wähle ein hervorgehobenes Objekt.';
    notifyListeners();
  }

  void cancelTool({String? reason}) {
    selectedTool = null;
    message = reason;
    notifyListeners();
  }

  bool canTarget(GameTool tool, String id) =>
      isRunning && simulation.canApply(tool, id);

  bool applyTool(GameTool tool, String targetId) {
    final reason = !isRunning
        ? 'Lauf zuerst starten oder fortsetzen.'
        : simulation.rejectionFor(tool, targetId);
    if (reason != null) {
      message = reason;
      notifyListeners();
      return false;
    }
    simulation.schedule(
      ToolCommand(tick: state.tick + 1, tool: tool, targetId: targetId),
    );
    selectedTool = null;
    message = null;
    onFeedback(switch (tool) {
      GameTool.pause => FeedbackEvent.tool,
      GameTool.rewind => FeedbackEvent.rewind,
      GameTool.reset => FeedbackEvent.reset,
    });
    notifyListeners();
    checkpoint();
    return true;
  }

  // Compatibility for the original phase1 test scene.
  void toggleBarrier() =>
      applyTool(GameTool.pause, simulation.level.objects.first.id);

  void advance(double seconds) {
    if (!isRunning) return;
    final before = state;
    final actionsBefore = simulation.actionLog.length;
    _clock.advance(seconds, simulation.step);
    final after = state;
    frame.value = after.tick;
    final terminal = before.status != after.status;
    if (terminal) {
      selectedTool = null;
      if (after.status == SimulationStatus.won) {
        onWon();
        onFeedback(FeedbackEvent.success);
      } else if (after.status == SimulationStatus.lost) {
        onFeedback(FeedbackEvent.collision);
      }
    }
    final effectChanged = before.objects.entries.any(
      (e) => (e.value.pauseTicks > 0) != (after.objects[e.key]!.pauseTicks > 0),
    );
    if (terminal ||
        effectChanged ||
        actionsBefore != simulation.actionLog.length) {
      notifyListeners();
    }
    if (terminal ||
        actionsBefore != simulation.actionLog.length ||
        before.tick ~/ 60 != after.tick ~/ 60) {
      checkpoint();
    }
  }

  @override
  void dispose() {
    frame.dispose();
    super.dispose();
  }
}
