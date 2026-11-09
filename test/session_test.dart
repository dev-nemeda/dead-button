import 'package:dead_button/game/engine/game_session.dart';
import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:dead_button/game/tools/tool_command.dart';
import 'package:dead_button/levels/level_definition.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  test('REWIND and RESET emit their own local feedback events', () {
    final level = LevelDefinition.fromJson({
      ...fixtureLevel().toJson(),
      'tools': {'pause': 1, 'rewind': 1, 'reset': 1},
    });
    final events = <String>[];
    final session = GameSession(
      level: level,
      onWon: () {},
      onFeedback: (event) => events.add(event.name),
    );
    session.startOrResume();
    expect(session.applyTool(GameTool.rewind, 'b1'), isTrue);
    session.advance(1 / 60);
    expect(session.applyTool(GameTool.reset, 'b1'), isTrue);
    expect(events, ['rewind', 'reset']);
    session.dispose();
  });
  test('background time is discarded until the player explicitly resumes', () {
    final session = GameSession(
      level: fixtureLevel(),
      onWon: () {},
      onFeedback: (_) {},
    );
    session.startOrResume();
    session.advance(0.5);
    expect(session.state.tick, 30);
    session.suspend();
    session.advance(60);
    expect(session.state.tick, 30);
    session.startOrResume();
    session.advance(0.5);
    expect(session.state.tick, 60);
    session.dispose();
  });

  test(
    'successful run emits completion once and reset starts a clean round',
    () {
      var completions = 0;
      final session = GameSession(
        level: fixtureLevel(),
        onWon: () => completions++,
        onFeedback: (_) {},
      );
      session.startOrResume();
      session.advance(89 / 60);
      session.toggleBarrier();
      session.advance(4);
      expect(session.state.status, SimulationStatus.won);
      expect(completions, 1);
      session.advance(4);
      expect(completions, 1);
      session.restart();
      expect(session.state.status, SimulationStatus.ready);
      expect(session.state.tick, 0);
      session.dispose();
    },
  );
}
