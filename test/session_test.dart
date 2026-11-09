import 'package:dead_button/game/engine/game_session.dart';
import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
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
