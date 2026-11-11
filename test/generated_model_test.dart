import 'dart:convert';
import 'dart:io';

import 'package:dead_button/generation/generated_level.dart';
import 'package:dead_button/game/tools/tool_command.dart';
import 'package:dead_button/levels/level_definition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> record() {
    final catalog =
        jsonDecode(File('assets/levels/campaign.json').readAsStringSync())
            as Map<String, dynamic>;
    final level = Map<String, dynamic>.from(
      (catalog['levels'] as List).first as Map,
    );
    level.addAll({
      'id': 'g1-easy-42',
      'source': 'generated',
      'seed': 42,
      'generatorVersion': 'g1',
    });
    return {
      'schemaVersion': 1,
      'seed': 42,
      'generatorVersion': 'g1',
      'difficulty': 'easy',
      'level': level,
      'solution': [
        {'tick': 95, 'tool': 'pause', 'targetId': 'b1'},
      ],
      'assessment': {'minimumActions': 1, 'toleranceTicks': 12, 'score': 4},
      'configuration': {'simulationHz': 60},
      'fingerprint': {'route': 'test'},
    };
  }

  test(
    'a stored generated challenge retains provenance and executable commands',
    () {
      final value = GeneratedLevel.fromJson(record());
      final restored = GeneratedLevel.fromJson(
        jsonDecode(jsonEncode(value.toJson())) as Map<String, dynamic>,
      );
      expect(restored.seed, 42);
      expect(restored.generatorVersion, 'g1');
      expect(restored.level.source, LevelSource.generated);
      expect(restored.level.seed, 42);
      expect(restored.solution.single.tool, GameTool.pause);
      expect(restored.difficulty.label, 'EINFACH');
      expect(restored.toJson(), value.toJson());
    },
  );

  test('contradictory or unsupported provenance is rejected', () {
    final wrong = record();
    (wrong['level'] as Map)['seed'] = 9;
    expect(() => GeneratedLevel.fromJson(wrong), throwsFormatException);
    expect(
      () => GeneratedLevel.fromJson({...record(), 'schemaVersion': 99}),
      throwsFormatException,
    );
  });
}
