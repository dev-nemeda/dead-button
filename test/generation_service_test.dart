import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:dead_button/generation/generated_level.dart';
import 'package:dead_button/modes/generation_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/mode_fixtures.dart';

void hangingGenerationWorker(List<Object?> message) {
  final request = message[1] as Map;
  final file = File(
    ((request['recent'] as List).first as Map)['sentinel'] as String,
  );
  while (true) {
    file.writeAsStringSync('x', mode: FileMode.append);
    sleep(const Duration(milliseconds: 2));
  }
}

void brokenGenerationWorker(List<Object?> message) =>
    throw StateError('worker exploded');

void successfulGenerationWorker(List<Object?> message) {
  final request = message[1] as Map;
  (message[0] as SendPort).send(
    GenerationResult(
      level: modeChallenge(seed: request['seed'] as int),
      metrics: const {},
    ).toJson(),
  );
}

void emptyGenerationWorker(List<Object?> message) {}

void main() {
  test(
    'fallback rotation visits a complete pool beyond the recent window',
    () async {
      final assets = modeAssets();
      final index =
          jsonDecode(assets[GenerationService.indexAsset]!)
              as Map<String, dynamic>;
      final paths = List.generate(
        32,
        (i) => 'assets/generated/g1/expert_pool_$i.json',
      );
      (index['fallbacks'] as Map<String, dynamic>)['expert'] = paths;
      assets[GenerationService.indexAsset] = jsonEncode(index);
      for (var i = 0; i < paths.length; i++) {
        assets[paths[i]] = jsonEncode(
          modeChallenge(seed: 4000 + i, difficulty: Difficulty.expert).toJson(),
        );
      }
      final worker = FixtureGenerationWorker()..reject = true;
      final service = GenerationService(
        worker: worker,
        maxSeedAttempts: 1,
        assetLoader: (path) async => assets[path]!,
      );
      final chosen = <String>[];
      for (var index = 25; index < 89; index++) {
        final recent = chosen.reversed.take(12).toList().reversed.toList();
        final outcome = await service.infinite(
          index: index,
          recentFallbackAssets: recent,
        );
        expect(recent, isNot(contains(outcome.assetPath)));
        chosen.add(outcome.assetPath!);
      }
      expect(chosen.first, 'assets/generated/g1/expert_pool_24.json');
      expect(chosen.take(32).toSet(), hasLength(32));
      expect(chosen.skip(32).toSet(), hasLength(32));
    },
  );

  test(
    'fallback skips a similar unused leaf and loads only through a distinct leaf',
    () async {
      final assets = modeAssets();
      final fingerprint = <String, dynamic>{
        'route': 'H10/V10',
        'count': 1,
        'motionKinds': ['linear-vertical'],
        'placement': [8],
        'movement': [
          [0, 8, 0, 0],
        ],
        'strategy': 'pause',
        'timing': [10],
      };
      final firstPath = 'assets/generated/g1/easy_0.json';
      final secondPath = 'assets/generated/g1/easy_1.json';
      final firstJson = jsonDecode(assets[firstPath]!) as Map<String, dynamic>;
      firstJson['fingerprint'] = fingerprint;
      assets[firstPath] = jsonEncode(firstJson);
      final secondJson =
          jsonDecode(assets[secondPath]!) as Map<String, dynamic>;
      secondJson['fingerprint'] = {
        ...fingerprint,
        'route': 'V10/H10',
        'strategy': 'rewind',
      };
      assets[secondPath] = jsonEncode(secondJson);
      final reads = <String>[];
      final service = GenerationService(
        worker: FixtureGenerationWorker()..reject = true,
        maxSeedAttempts: 1,
        assetLoader: (path) async {
          reads.add(path);
          return assets[path]!;
        },
      );
      final outcome = await service.infinite(index: 1, recent: [fingerprint]);
      expect(outcome.challenge.seed, 501);
      expect(outcome.assetPath, secondPath);
      expect(outcome.fallbackReason, isNot(contains('fallbackPoolReused')));
      expect(reads, [GenerationService.indexAsset, firstPath, secondPath]);
    },
  );

  test(
    'a fully similar pool remains playable and marks least recent reuse',
    () async {
      final assets = modeAssets();
      final fingerprint = <String, dynamic>{
        'route': 'H10/V10',
        'count': 1,
        'motionKinds': ['linear-vertical'],
        'placement': [8],
        'movement': [
          [0, 8, 0, 0],
        ],
        'strategy': 'pause',
        'timing': [10],
      };
      const firstPath = 'assets/generated/g1/easy_0.json';
      const secondPath = 'assets/generated/g1/easy_1.json';
      for (final path in [firstPath, secondPath]) {
        final json = jsonDecode(assets[path]!) as Map<String, dynamic>;
        json['fingerprint'] = fingerprint;
        assets[path] = jsonEncode(json);
      }
      final service = GenerationService(
        worker: FixtureGenerationWorker()..reject = true,
        maxSeedAttempts: 1,
        assetLoader: (path) async => assets[path]!,
      );
      final outcome = await service.infinite(
        index: 1,
        recent: [fingerprint],
        recentFallbackAssets: [secondPath, firstPath],
      );
      expect(outcome.assetPath, secondPath);
      expect(outcome.source, GenerationSource.fallback);
      expect(outcome.fallbackReason, contains('fallbackPoolReused'));
      final withUnused = await service.infinite(
        index: 1,
        recent: [fingerprint],
      );
      expect(withUnused.assetPath, firstPath);
      expect(withUnused.fallbackReason, contains('fallbackPoolReused'));
    },
  );

  test(
    'production isolate forwards deterministic operation limits to the real generator',
    () async {
      final worker = IsolateGenerationWorker();
      final result = await worker.generate(
        const GenerationRequest(
          seed: 12,
          difficulty: Difficulty.expert,
          limits: GenerationLimits(maxSimulationSteps: 0),
        ),
      );
      expect(result.level, isNull);
      expect(result.rejectionReason, 'budgetExceeded');
    },
  );

  test(
    'normal worker result survives exit and empty exits fail promptly',
    () async {
      final worker = IsolateGenerationWorker(
        entrypoint: successfulGenerationWorker,
        timeout: const Duration(seconds: 1),
      );
      for (var seed = 1; seed <= 6; seed++) {
        final result = await worker.generate(
          GenerationRequest(seed: seed, difficulty: Difficulty.easy),
        );
        expect(result.level?.seed, seed);
      }
      final empty = IsolateGenerationWorker(
        entrypoint: emptyGenerationWorker,
        timeout: const Duration(seconds: 1),
      );
      await expectLater(
        empty.generate(
          const GenerationRequest(seed: 8, difficulty: Difficulty.easy),
        ),
        throwsStateError,
      );
    },
  );

  test(
    'finite rejected seeds use a checked fallback and avoid recent fallback',
    () async {
      final assets = modeAssets();
      final reads = <String>[];
      final worker = FixtureGenerationWorker()..reject = true;
      final service = GenerationService(
        worker: worker,
        maxSeedAttempts: 3,
        assetLoader: (path) async {
          reads.add(path);
          return assets[path]!;
        },
      );
      final first = await service.infinite(index: 1);
      expect(first.source, GenerationSource.fallback);
      expect(first.challenge.seed, 500);
      expect(first.fallbackReason, isNotNull);
      expect(worker.requests, hasLength(3));
      expect(worker.requests.map((r) => r.seed).toSet(), hasLength(3));
      expect(reads, [
        'assets/generated/g1/index.json',
        'assets/generated/g1/easy_0.json',
      ]);
      final second = await service.infinite(
        index: 2,
        recent: [first.challenge.fingerprint],
        recentFallbackAssets: [first.assetPath!],
      );
      expect(second.challenge.seed, 501);
      expect(second.source, GenerationSource.fallback);
      expect(reads.last, 'assets/generated/g1/easy_1.json');
    },
  );

  test(
    'successful generation retains actual seed and bounded request limits',
    () async {
      final worker = FixtureGenerationWorker()..seedOffset = 90;
      final service = GenerationService(
        worker: worker,
        assetLoader: (_) async => throw StateError('Must not load'),
      );
      final result = await service.infinite(index: 13);
      expect(result.source, GenerationSource.generated);
      expect(result.challenge.seed, worker.requests.single.seed + 90);
      expect(result.challenge.difficulty, Difficulty.hard);
      expect(worker.requests.single.limits.maxSimulationSteps, 250000);
      expect(worker.requests.single.limits.maxTrials, 1200);
    },
  );

  test(
    'daily uses fixed g1 UTC ordinal catalog without consulting worker',
    () async {
      final assets = modeAssets();
      final reads = <String>[];
      final worker = FixtureGenerationWorker()..fail = true;
      final service = GenerationService(
        worker: worker,
        assetLoader: (path) async {
          reads.add(path);
          return assets[path]!;
        },
      );
      final epoch = await service.daily(DateTime.utc(1970));
      final day365 = await service.daily(DateTime.utc(1971));
      final cycle = await service.daily(DateTime.utc(1971, 1, 2));
      final beforeEpoch = await service.daily(DateTime.utc(1969, 12, 31));
      final offset = await service.daily(
        DateTime.parse('1970-01-02T00:30:00+02:00'),
      );
      expect(epoch.dateSeed, 0);
      expect(epoch.challenge.seed, 1000);
      expect(day365.dateSeed, 365);
      expect(day365.challenge.seed, 1365);
      expect(cycle.dateSeed, 366);
      expect(cycle.challenge.seed, 1000);
      expect(beforeEpoch.dateSeed, -1);
      expect(beforeEpoch.challenge.seed, 1365);
      expect(offset.dateSeed, 0);
      expect(offset.challenge.seed, 1000);
      expect(worker.requests, isEmpty);
      expect(reads.where((p) => p.endsWith('index.json')), hasLength(1));
      expect(
        reads.where((p) => !p.endsWith('index.json')).toSet(),
        hasLength(2),
      );
    },
  );

  test(
    'daily rejects malformed index and unavailable records visibly',
    () async {
      final assets = modeAssets();
      final index =
          jsonDecode(assets['assets/generated/g1/index.json']!)
              as Map<String, dynamic>;
      index['daily'] = <String>[];
      final malformed = GenerationService(
        assetLoader: (_) async => jsonEncode(index),
      );
      await expectLater(
        malformed.daily(DateTime.utc(1970)),
        throwsFormatException,
      );
      final missing = GenerationService(
        assetLoader: (path) async {
          if (path.endsWith('index.json')) return assets[path]!;
          throw StateError('Missing leaf');
        },
      );
      await expectLater(missing.daily(DateTime.utc(1970)), throwsStateError);
    },
  );

  test(
    'catalog fallback pools cannot cause more than 32 candidate scans',
    () async {
      final assets = modeAssets();
      final index =
          jsonDecode(assets[GenerationService.indexAsset]!)
              as Map<String, dynamic>;
      (index['fallbacks'] as Map<String, dynamic>)['easy'] = List.generate(
        33,
        (i) => 'assets/generated/g1/unbounded_$i.json',
      );
      final reads = <String>[];
      final service = GenerationService(
        worker: FixtureGenerationWorker()..reject = true,
        maxSeedAttempts: 1,
        assetLoader: (path) async {
          reads.add(path);
          if (path == GenerationService.indexAsset) return jsonEncode(index);
          return assets['assets/generated/g1/easy_0.json']!;
        },
      );
      await expectLater(service.infinite(index: 1), throwsFormatException);
      expect(reads, [GenerationService.indexAsset]);
    },
  );

  test(
    'worker errors reach caller and timeout kills a running isolate',
    () async {
      final errorWorker = IsolateGenerationWorker(
        entrypoint: brokenGenerationWorker,
        timeout: const Duration(seconds: 1),
      );
      await expectLater(
        errorWorker.generate(
          const GenerationRequest(seed: 1, difficulty: Difficulty.easy),
        ),
        throwsStateError,
      );
      final temp = Directory.systemTemp.createTempSync('dead-button-worker-');
      addTearDown(() => temp.deleteSync(recursive: true));
      final file = File('${temp.path}/heartbeat');
      final hung = IsolateGenerationWorker(
        entrypoint: hangingGenerationWorker,
        timeout: const Duration(milliseconds: 350),
      );
      final clock = Stopwatch()..start();
      await expectLater(
        hung.generate(
          GenerationRequest(
            seed: 1,
            difficulty: Difficulty.easy,
            recent: [
              {'sentinel': file.path},
            ],
          ),
        ),
        throwsA(isA<TimeoutException>()),
      );
      expect(clock.elapsed, lessThan(const Duration(seconds: 2)));
      expect(file.existsSync(), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final size = file.lengthSync();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(
        file.lengthSync(),
        size,
        reason: 'Timed out worker must be killed, not left running',
      );
    },
  );
}
