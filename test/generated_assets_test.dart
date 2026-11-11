import 'dart:convert';
import 'dart:io';

import 'package:dead_button/generation/level_generator.dart';
import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:dead_button/game/tools/tool_command.dart';
import 'package:flutter_test/flutter_test.dart';

GeneratedLevel readChallenge(String path) => GeneratedLevel.fromJson(
  jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>,
);

SimulationStatus play(GeneratedLevel challenge, List<ToolCommand> commands) {
  final simulation = PulseSimulation(challenge.level)..start();
  for (final command in commands) {
    simulation.schedule(command);
  }
  final max =
      (challenge.level.totalDistance / challenge.level.pulseSpeed).ceil() + 2;
  while (simulation.state.status == SimulationStatus.running &&
      simulation.state.tick < max) {
    simulation.step();
  }
  expect(simulation.actionLog.every((outcome) => outcome.accepted), isTrue);
  return simulation.state.status;
}

void main() {
  final index =
      jsonDecode(File('assets/generated/g1/index.json').readAsStringSync())
          as Map<String, dynamic>;
  final paths = (index['daily'] as List).cast<String>();

  test('archive builder refuses accidental in-place replacement', () async {
    final before = File('assets/generated/g1/index.json').lastModifiedSync();
    final result = await Process.run('dart', [
      'run',
      'tool/build_generated_assets.dart',
    ]);
    expect(
      result.exitCode,
      64,
      reason: 'Archived published Daily leaves must not be overwritten.',
    );
    expect(File('assets/generated/g1/index.json').lastModifiedSync(), before);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('g1 archive fingerprint and calendar indexing stay immutable', () {
    expect(paths, hasLength(366));
    expect(paths.toSet(), hasLength(366));
    expect(index['dailyPolicy'], 'utc-epoch-day-mod366-g1');
    for (final difficulty in Difficulty.values) {
      final fallback = ((index['fallbacks'] as Map)[difficulty.name] as List)
          .cast<String>();
      expect(fallback, hasLength(32));
      for (final path in fallback) {
        expect(readChallenge(path).difficulty, difficulty);
      }
    }
    var digest = 2166136261;
    for (final name in ['assets/generated/g1/index.json', ...paths]) {
      for (final byte in [
        ...utf8.encode(name),
        ...File(name).readAsBytesSync(),
      ]) {
        digest = ((digest ^ byte) * 16777619) & 0xffffffff;
      }
    }
    expect(
      digest,
      1673314953,
      reason:
          'Freeze the reviewed g1 catalog; new algorithms require a new archive.',
    );
  });

  test('archived seeds reproduce with their explicit g1 implementation', () {
    for (var i = 0; i < paths.length; i += 23) {
      final stored = readChallenge(paths[i]);
      final reproduced = const LevelGenerator.forVersion(
        'g1',
      ).generate(seed: stored.seed, difficulty: stored.difficulty).level;
      expect(reproduced?.toJson(), stored.toJson(), reason: paths[i]);
    }
  });

  for (final path in paths) {
    test(
      'archived proof ${path.split('/').last} wins, needs every action, and tolerates mixed boundaries',
      () {
        final challenge = readChallenge(path);
        expect(challenge.solution.length, challenge.level.objects.length);
        expect(
          challenge.assessment['minimumActions'],
          challenge.solution.length,
        );
        expect(play(challenge, challenge.solution), SimulationStatus.won);
        for (var omitted = 0; omitted < challenge.solution.length; omitted++) {
          expect(
            play(challenge, [
              for (var j = 0; j < challenge.solution.length; j++)
                if (j != omitted) challenge.solution[j],
            ]),
            SimulationStatus.lost,
          );
        }
        for (var mask = 0; mask < (1 << challenge.solution.length); mask++) {
          final commands = [
            for (var j = 0; j < challenge.solution.length; j++)
              ToolCommand(
                tick:
                    challenge.solution[j].tick +
                    ((mask & (1 << j)) == 0 ? -12 : 12),
                tool: challenge.solution[j].tool,
                targetId: challenge.solution[j].targetId,
              ),
          ];
          expect(
            play(challenge, commands),
            SimulationStatus.won,
            reason: '$path mask$mask',
          );
        }
      },
    );
  }
}
