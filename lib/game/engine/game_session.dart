import 'package:flutter/foundation.dart';

import '../../audio/feedback_service.dart';
import '../../levels/level_definition.dart';
import '../simulation/fixed_step_clock.dart';
import '../simulation/pulse_simulation.dart';
import '../tools/tool_command.dart';

/// UI/lifecycle adapter. Puzzle rules remain in PulseSimulation.
final class GameSession extends ChangeNotifier {
  GameSession({
    required LevelDefinition level,
    required this.onWon,
    required this.onFeedback,
  }) : simulation = PulseSimulation(level);

  final PulseSimulation simulation;
  final void Function() onWon;
  final void Function(FeedbackEvent) onFeedback;
  final FixedStepClock _clock = FixedStepClock();
  bool suspended = false;
  SimulationState get state => simulation.state;

  void startOrResume() {
    if (suspended) {
      suspended = false;
    } else if (state.status == SimulationStatus.won ||
        state.status == SimulationStatus.lost) {
      simulation.reset();
    }
    _clock.reset();
    simulation.start();
    notifyListeners();
  }

  void restart() {
    simulation.reset();
    _clock.reset();
    suspended = false;
    notifyListeners();
  }

  void suspend() {
    if (state.status != SimulationStatus.running || suspended) return;
    suspended = true;
    _clock.reset();
    notifyListeners();
  }

  void toggleBarrier() {
    if (state.status != SimulationStatus.running || suspended) return;
    simulation.schedule(
      ToolCommand(tick: state.tick + 1, tool: GameTool.pauseBarrier),
    );
    onFeedback(FeedbackEvent.tool);
  }

  void advance(double seconds) {
    if (suspended || state.status != SimulationStatus.running) return;
    final before = state;
    _clock.advance(seconds, simulation.step);
    final after = state;
    if (before.status != after.status) {
      if (after.status == SimulationStatus.won) {
        onWon();
        onFeedback(FeedbackEvent.success);
      } else if (after.status == SimulationStatus.lost) {
        onFeedback(FeedbackEvent.collision);
      }
    }
    if (before.status != after.status ||
        before.barrierFrozen != after.barrierFrozen) {
      notifyListeners();
    }
  }
}
