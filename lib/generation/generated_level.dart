import 'dart:convert';

import '../game/tools/tool_command.dart';
import '../levels/level_definition.dart';

enum Difficulty {
  easy,
  medium,
  hard,
  expert;

  String get label => switch (this) {
    easy => 'EINFACH',
    medium => 'MITTEL',
    hard => 'SCHWIERIG',
    expert => 'EXPERTE',
  };
}

final class GenerationLimits {
  const GenerationLimits({
    this.maxSimulationSteps = 250000,
    this.maxTrials = 1200,
  });
  final int maxSimulationSteps, maxTrials;
}

/// A versioned, self-contained proof-carrying level. Saved definitions are never
/// silently replaced by a newer generator's interpretation of their seed.
final class GeneratedLevel {
  GeneratedLevel({
    required this.level,
    required this.seed,
    required this.generatorVersion,
    required this.difficulty,
    required List<ToolCommand> solution,
    required Map<String, dynamic> assessment,
    required Map<String, dynamic> configuration,
    required Map<String, dynamic> fingerprint,
  }) : solution = List.unmodifiable(solution),
       assessment = _freezeMap(assessment),
       configuration = _freezeMap(configuration),
       fingerprint = _freezeMap(fingerprint);

  factory GeneratedLevel.fromJson(Map<String, dynamic> json) {
    try {
      if (json['schemaVersion'] != 1) {
        throw const FormatException('Unknown generated record schema.');
      }
      final seed = json['seed'] as int;
      final version = json['generatorVersion'] as String;
      final level = LevelDefinition.fromJson(
        Map<String, dynamic>.from(json['level'] as Map),
      );
      final commands = (json['solution'] as List)
          .map((e) => ToolCommand.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      if (seed < 0 ||
          seed > 0xffffffff ||
          version.isEmpty ||
          level.source != LevelSource.generated ||
          level.seed != seed ||
          level.generatorVersion != version ||
          commands.isEmpty ||
          commands.length > 16 ||
          commands.any(
            (c) =>
                c.tick < 1 ||
                c.rewindTicks != 120 ||
                !level.objects.any((o) => o.id == c.targetId),
          )) {
        throw const FormatException(
          'Contradictory generated provenance/proof.',
        );
      }
      return GeneratedLevel(
        level: level,
        seed: seed,
        generatorVersion: version,
        difficulty: Difficulty.values.byName(json['difficulty'] as String),
        solution: commands,
        assessment: Map<String, dynamic>.from(json['assessment'] as Map),
        configuration: Map<String, dynamic>.from(json['configuration'] as Map),
        fingerprint: Map<String, dynamic>.from(json['fingerprint'] as Map),
      );
    } on FormatException {
      rethrow;
    } on Object {
      throw const FormatException('Malformed generated level record.');
    }
  }

  final LevelDefinition level;
  final int seed;
  final String generatorVersion;
  final Difficulty difficulty;
  final List<ToolCommand> solution;
  final Map<String, dynamic> assessment, configuration, fingerprint;

  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'seed': seed,
    'generatorVersion': generatorVersion,
    'difficulty': difficulty.name,
    'level': level.toJson(),
    'solution': solution.map((c) => c.toJson()).toList(),
    'assessment': _copyMap(assessment),
    'configuration': _copyMap(configuration),
    'fingerprint': _copyMap(fingerprint),
  };
}

final class GenerationResult {
  const GenerationResult({
    this.level,
    this.rejectionReason,
    required this.metrics,
  });
  final GeneratedLevel? level;
  final String? rejectionReason;
  final Map<String, dynamic> metrics;
  Map<String, dynamic> toJson() => {
    'level': level?.toJson(),
    'rejectionReason': rejectionReason,
    'metrics': metrics,
  };
}

Map<String, dynamic> _copyMap(Map<String, dynamic> map) =>
    jsonDecode(jsonEncode(map)) as Map<String, dynamic>;

Map<String, dynamic> _freezeMap(Map<String, dynamic> map) {
  Object? freeze(Object? value) => switch (value) {
    Map<Object?, Object?> v => Map<String, dynamic>.unmodifiable({
      for (final e in v.entries) e.key as String: freeze(e.value),
    }),
    List<Object?> v => List<Object?>.unmodifiable(v.map(freeze)),
    _ => value,
  };
  return freeze(_copyMap(map))! as Map<String, dynamic>;
}
