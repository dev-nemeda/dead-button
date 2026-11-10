import 'dart:convert';
import 'dart:io';

import 'package:dead_button/generation/generated_level.dart';
import 'package:dead_button/modes/generation_service.dart';
import 'package:dead_button/modes/mode_store.dart';

final class MemoryModeStore implements ModeStore {
  MemoryModeStore([Map<String, String>? initial]) : values = {...?initial};
  final Map<String, String> values;
  final reads = <String>[];
  final writes = <String>[];
  bool failWrites = false;
  bool failReads = false;
  String? failWriteKey;
  Future<void> Function(String key)? beforeRead;

  @override
  Future<String?> read(String key) async {
    reads.add(key);
    if (failReads) throw StateError('Read unavailable');
    await beforeRead?.call(key);
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (failWrites || key == failWriteKey) throw StateError('Disk unavailable');
    writes.add(key);
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    if (failWrites) throw StateError('Disk unavailable');
    values.remove(key);
  }
}

GeneratedLevel modeChallenge({
  int seed = 17,
  Difficulty difficulty = Difficulty.easy,
}) {
  final campaign =
      jsonDecode(File('assets/levels/campaign.json').readAsStringSync())
          as Map<String, dynamic>;
  final level =
      Map<String, dynamic>.from((campaign['levels'] as List).first as Map)
        ..['source'] = 'generated'
        ..['id'] = 'test_g1_$seed'
        ..['seed'] = seed
        ..['generatorVersion'] = 'g1';
  return GeneratedLevel.fromJson({
    'schemaVersion': 1,
    'seed': seed,
    'generatorVersion': 'g1',
    'difficulty': difficulty.name,
    'level': level,
    'solution': (level['solution'] as Map)['actions'],
    'assessment': {'minimumActions': 1},
    'configuration': {'version': 1, 'fixture': true},
    'fingerprint': {'route': 'test-$seed'},
  });
}

final class FixtureGenerationWorker implements GenerationWorker {
  final requests = <GenerationRequest>[];
  bool reject = false;
  bool fail = false;
  int seedOffset = 0;

  @override
  Future<GenerationResult> generate(GenerationRequest request) async {
    requests.add(request);
    if (fail) throw StateError('Worker failed');
    return GenerationResult(
      level: reject
          ? null
          : modeChallenge(
              seed: request.seed + seedOffset,
              difficulty: request.difficulty,
            ),
      rejectionReason: reject ? 'budgetExceeded' : null,
      metrics: const {},
    );
  }
}

Map<String, String> modeAssets() {
  final entries = <String, String>{};
  final fallbacks = <String, List<String>>{};
  for (final difficulty in Difficulty.values) {
    fallbacks[difficulty.name] = [];
    for (var i = 0; i < 2; i++) {
      final path = 'assets/generated/g1/${difficulty.name}_$i.json';
      fallbacks[difficulty.name]!.add(path);
      entries[path] = jsonEncode(
        modeChallenge(
          seed: 500 + difficulty.index * 10 + i,
          difficulty: difficulty,
        ).toJson(),
      );
    }
  }
  final daily = List<String>.generate(366, (i) {
    final path = 'assets/generated/g1/daily_$i.json';
    entries[path] = jsonEncode(modeChallenge(seed: 1000 + i).toJson());
    return path;
  });
  entries['assets/generated/g1/index.json'] = jsonEncode({
    'schemaVersion': 1,
    'generatorVersion': 'g1',
    'fallbacks': fallbacks,
    'daily': daily,
  });
  return entries;
}

GenerationService fixtureGenerationService([FixtureGenerationWorker? worker]) {
  final assets = modeAssets();
  return GenerationService(
    worker: worker ?? FixtureGenerationWorker(),
    assetLoader: (path) async {
      if (!assets.containsKey(path)) throw StateError('Unknown asset $path');
      return assets[path]!;
    },
  );
}
