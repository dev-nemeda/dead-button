import 'g1_generator.dart' show G1Generator;
import 'generated_level.dart';

export 'generated_level.dart';

/// Explicit registry: unknown versions are rejected, never silently remapped.
final class LevelGenerator {
  const LevelGenerator() : generatorVersion = version;
  const LevelGenerator.forVersion(this.generatorVersion);
  static const version = 'g1';
  final String generatorVersion;

  GenerationResult generate({
    required int seed,
    required Difficulty difficulty,
    GenerationLimits limits = const GenerationLimits(),
    List<Map<String, dynamic>> recent = const [],
  }) {
    if (generatorVersion != G1Generator.version) {
      return const GenerationResult(
        rejectionReason: 'unsupportedGeneratorVersion',
        metrics: {
          'generationMicros': 0,
          'solverMicros': 0,
          'simulationSteps': 0,
          'trials': 0,
        },
      );
    }
    return const G1Generator().generate(
      seed: seed,
      difficulty: difficulty,
      limits: limits,
      recent: recent,
    );
  }
}
