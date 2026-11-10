import 'dart:async';
import 'dart:convert';

import 'package:dead_button/generation/generated_level.dart';
import 'package:dead_button/modes/generation_service.dart';
import 'package:dead_button/modes/mode_controller.dart';
import 'package:dead_button/modes/mode_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/mode_fixtures.dart';

final class DeferredGenerationWorker implements GenerationWorker {
  final started = Completer<GenerationRequest>();
  final result = Completer<GenerationResult>();

  @override
  Future<GenerationResult> generate(GenerationRequest request) {
    started.complete(request);
    return result.future;
  }
}

ModeController controller(
  MemoryModeStore store, {
  FixtureGenerationWorker? worker,
  DateTime Function()? now,
}) => ModeController(
  repository: ModeRepository(store),
  service: fixtureGenerationService(worker),
  now: now,
);

void main() {
  test(
    'active Daily remains pinned and saves attempts, checkpoints and completion across midnight',
    () async {
      var now = DateTime.utc(1970, 1, 1, 23, 59, 50);
      final store = MemoryModeStore();
      final modes = controller(store, now: () => now);
      final run = (await modes.openDaily())!;
      expect(run.date, '1970-01-01');
      modes.recordAttempt(run);
      await modes.retrySave();
      now = DateTime.utc(1970, 1, 2, 0, 0, 10);
      modes.saveRun(run, {
        'levelId': run.challenge.level.id,
        'status': 'running',
        'tick': 180,
      });
      await modes.retrySave();
      expect(modes.snapshotFor(run)?['tick'], 180);
      final checkpoint =
          jsonDecode(store.values['dead_button.modes.run.daily:1970-01-01']!)
              as Map;
      expect((checkpoint['snapshot'] as Map)['tick'], 180);
      modes.recordAttempt(run);
      await modes.complete(run);
      final state = jsonDecode(store.values[ModeRepository.indexKey]!) as Map;
      final oldDay = (state['daily'] as List).single as Map;
      expect(oldDay['date'], '1970-01-01');
      expect(oldDay['attempts'], 2);
      expect(oldDay['completed'], isTrue);
      expect(modes.daily.date, '1970-01-02');
      expect(modes.daily.attempts, 0);
      expect(modes.daily.completed, isFalse);
      final today = (await modes.openDaily())!;
      expect(today.date, '1970-01-02');
      modes.recordAttempt(run);
      await modes.complete(run);
      expect(modes.daily.attempts, 0);
      expect(modes.daily.completed, isFalse);
      modes.dispose();
      final reopened = controller(store, now: () => now);
      await reopened.openDaily('1970-01-01');
      final durableState =
          jsonDecode(store.values[ModeRepository.indexKey]!) as Map;
      final durableOldDay = (durableState['daily'] as List)
          .cast<Map<String, dynamic>>()
          .singleWhere((entry) => entry['date'] == '1970-01-01');
      expect(durableOldDay['attempts'], 2);
      expect(durableOldDay['completed'], isTrue);
      expect(reopened.daily.completed, isFalse);
      reopened.dispose();
    },
  );

  test(
    'an explicit dated replay may finish loading across UTC midnight',
    () async {
      var now = DateTime.utc(1970, 1, 1, 23, 59, 50);
      final store = MemoryModeStore();
      final first = controller(store, now: () => now);
      final run = (await first.openDaily('1970-01-01'))!;
      first.saveRun(run, {
        'levelId': run.challenge.level.id,
        'status': 'running',
        'tick': 99,
      });
      await first.retrySave();
      first.dispose();
      final recordStarted = Completer<void>();
      final continueRead = Completer<void>();
      store.beforeRead = (key) async {
        if (key.contains('.record.')) {
          recordStarted.complete();
          await continueRead.future;
        }
      };
      final modes = controller(store, now: () => now);
      final opening = modes.openDaily('1970-01-01');
      await recordStarted.future;
      now = DateTime.utc(1970, 1, 2);
      continueRead.complete();
      final replay = await opening;
      expect(replay, isNotNull);
      expect(replay?.date, '1970-01-01');
      expect(modes.snapshotFor(replay!)?['tick'], 99);
      expect(modes.error, isNull);
      expect(modes.daily.completed, isFalse);
      modes.dispose();
    },
  );

  test(
    'visited record and checkpoint caches evict durable history and reload on replay',
    () async {
      final store = MemoryModeStore();
      final modes = controller(store);
      for (var day = 1; day <= 12; day++) {
        final date = '1970-01-${day.toString().padLeft(2, '0')}';
        final run = (await modes.openDaily(date))!;
        modes.saveRun(run, {
          'levelId': run.challenge.level.id,
          'status': 'running',
          'tick': day * 60,
        });
        await modes.retrySave();
      }
      store.reads.clear();
      final current = (await modes.openDaily('1970-01-12'))!;
      expect(modes.snapshotFor(current)?['tick'], 720);
      expect(store.reads, isEmpty);
      store.reads.clear();
      final oldest = (await modes.openDaily('1970-01-01'))!;
      expect(modes.snapshotFor(oldest)?['tick'], 60);
      expect(
        store.reads.where((key) => key.contains('.record.')),
        hasLength(1),
      );
      expect(store.reads.where((key) => key.contains('.run.')), hasLength(1));
      store.reads.clear();
      await modes.openDaily('1970-01-01');
      expect(store.reads, isEmpty);
      modes.dispose();
    },
  );

  test(
    'cache eviction retains failed record and checkpoint writes until retry',
    () async {
      final store = MemoryModeStore()..failWrites = true;
      final modes = controller(store);
      final first = (await modes.openDaily('1970-01-01'))!;
      modes.saveRun(first, {
        'levelId': first.challenge.level.id,
        'status': 'running',
        'tick': 73,
      });
      await modes.retrySave();
      for (var day = 2; day <= 12; day++) {
        await modes.openDaily('1970-01-${day.toString().padLeft(2, '0')}');
      }
      final resumed = (await modes.openDaily('1970-01-01'))!;
      expect(modes.snapshotFor(resumed)?['tick'], 73);
      expect(modes.saveError, isNotNull);
      store.failWrites = false;
      await modes.retrySave();
      expect(modes.saveError, isNull);
      final records = store.writes
          .where((key) => key.contains('.record.'))
          .toList();
      expect(records, hasLength(12));
      expect(
        store.writes.indexOf(ModeRepository.indexKey),
        greaterThan(store.writes.lastIndexOf(records.last)),
      );
      modes.dispose();
      final reopened = controller(store);
      final durable = (await reopened.openDaily('1970-01-01'))!;
      expect(reopened.snapshotFor(durable)?['tick'], 73);
      expect(reopened.daily.attempts, 0);
      reopened.dispose();
    },
  );

  test(
    'checkpoints update their own record without rewriting unchanged metadata',
    () async {
      final store = MemoryModeStore();
      final modes = controller(store);
      final run = (await modes.openInfinite())!;
      final baseline = store.writes
          .where((key) => key == ModeRepository.indexKey)
          .length;
      modes.saveRun(run, {
        'levelId': run.challenge.level.id,
        'status': 'running',
        'tick': 60,
      });
      modes.saveRun(run, {
        'levelId': run.challenge.level.id,
        'status': 'running',
        'tick': 120,
      });
      await modes.retrySave();
      expect(
        store.writes.where((key) => key == ModeRepository.indexKey),
        hasLength(baseline),
      );
      final checkpoint =
          jsonDecode(store.values['dead_button.modes.run.infinite:1']!) as Map;
      expect((checkpoint['snapshot'] as Map)['tick'], 120);
      modes.recordAttempt(run);
      await modes.retrySave();
      expect(
        store.writes.where((key) => key == ModeRepository.indexKey),
        hasLength(baseline + 1),
      );
      modes.dispose();
      final reopened = controller(store);
      final beforeReplay = store.writes
          .where((key) => key == ModeRepository.indexKey)
          .length;
      await reopened.openInfinite(1);
      expect(
        store.writes.where((key) => key == ModeRepository.indexKey),
        hasLength(beforeReplay),
      );
      reopened.dispose();
    },
  );

  test(
    'failed index and checkpoint writes retry with the correct metadata identity',
    () async {
      final store = MemoryModeStore()..failWriteKey = ModeRepository.indexKey;
      final modes = controller(store);
      final run = (await modes.openInfinite())!;
      expect(modes.saveError, isNotNull);
      expect(store.values[ModeRepository.indexKey], isNull);
      expect(
        store.values.keys.where((key) => key.contains('.record.')),
        hasLength(1),
      );
      store.failWriteKey = null;
      await modes.retrySave();
      expect(store.values[ModeRepository.indexKey], isNotNull);
      expect(modes.saveError, isNull);
      final successfulIndexes = store.writes
          .where((key) => key == ModeRepository.indexKey)
          .length;
      store.failWriteKey = 'dead_button.modes.run.infinite:1';
      modes.saveRun(run, {
        'levelId': run.challenge.level.id,
        'status': 'running',
        'tick': 180,
      });
      await modes.retrySave();
      expect(modes.saveError, isNotNull);
      store.failWriteKey = null;
      await modes.retrySave();
      expect(modes.saveError, isNull);
      expect(
        store.writes.where((key) => key == ModeRepository.indexKey),
        hasLength(successfulIndexes),
      );
      final checkpoint =
          jsonDecode(store.values['dead_button.modes.run.infinite:1']!) as Map;
      expect((checkpoint['snapshot'] as Map)['tick'], 180);
      await modes.resetProgress();
      expect(
        store.writes.where((key) => key == ModeRepository.indexKey),
        hasLength(successfulIndexes + 1),
      );
      final state = jsonDecode(store.values[ModeRepository.indexKey]!) as Map;
      expect(state['infinite'], isEmpty);
      modes.dispose();
    },
  );

  test(
    'stored fallback remains marked on replay and fresh generation clears its notice',
    () async {
      final store = MemoryModeStore();
      final first = controller(
        store,
        worker: FixtureGenerationWorker()..reject = true,
      );
      final run = (await first.openInfinite())!;
      expect(first.notice, contains('mitgelieferte'));
      await first.complete(run);
      first.dispose();
      final reopened = controller(store);
      await reopened.openInfinite(1);
      expect(reopened.notice, contains('mitgelieferte'));
      await reopened.openInfinite(2);
      expect(reopened.notice, isNull);
      reopened.dispose();
    },
  );

  test(
    'a default Daily open crossing UTC midnight cannot activate yesterday run',
    () async {
      final assets = modeAssets();
      final loadingLeaf = Completer<void>();
      final leaf = Completer<String>();
      var now = DateTime.utc(1970);
      final store = MemoryModeStore();
      final modes = ModeController(
        repository: ModeRepository(store),
        now: () => now,
        service: GenerationService(
          assetLoader: (path) async {
            if (path.endsWith('index.json')) return assets[path]!;
            loadingLeaf.complete();
            return leaf.future;
          },
        ),
      );
      final opening = modes.openDaily();
      await loadingLeaf.future;
      now = DateTime.utc(1970, 1, 2);
      leaf.complete(assets['assets/generated/g1/daily_0.json']!);
      expect(await opening, isNull);
      expect(modes.busy, isFalse);
      expect(modes.error, isNotNull);
      expect(store.values[ModeRepository.indexKey], isNull);
      modes.dispose();
    },
  );

  test(
    'reset cancels an asynchronous open before it can create progress',
    () async {
      final store = MemoryModeStore();
      final worker = DeferredGenerationWorker();
      final modes = ModeController(
        repository: ModeRepository(store),
        service: GenerationService(
          worker: worker,
          assetLoader: (_) async => throw StateError('Unexpected asset'),
        ),
      );
      await modes.initialize();
      final opening = modes.openInfinite();
      final request = await worker.started.future;
      await modes.resetProgress();
      worker.result.complete(
        GenerationResult(
          level: modeChallenge(seed: request.seed),
          metrics: const {},
        ),
      );
      expect(await opening, isNull);
      expect(modes.infiniteHistory, isEmpty);
      expect(modes.infiniteUnlocked, 1);
      expect(modes.busy, isFalse);
      modes.dispose();
    },
  );

  test(
    'mode history loads metadata without opening any challenge record',
    () async {
      final entries = <int, ModeEntry>{};
      for (var index = 1; index <= 500; index++) {
        entries[index] = ModeEntry(
          mode: GeneratedMode.infinite,
          recordId: 'g1_$index',
          seed: index,
          generatorVersion: 'g1',
          difficulty: Difficulty.easy,
          index: index,
          completed: index < 500,
          source: 'generated',
        );
      }
      final state = ModeState(infiniteUnlocked: 500, infinite: entries);
      final store = MemoryModeStore({
        ModeRepository.indexKey: jsonEncode(state.toJson()),
      });
      final modes = controller(store);
      await modes.initialize();
      expect(modes.infiniteHistory, hasLength(500));
      expect(modes.infiniteUnlocked, 500);
      expect(store.reads, [ModeRepository.indexKey]);
      modes.dispose();
    },
  );

  test(
    'reset preserves an unrecognized future snapshot even before opening it',
    () async {
      final store = MemoryModeStore();
      final first = controller(store);
      await first.initialize();
      final run = (await first.openInfinite())!;
      first.saveRun(run, {
        'levelId': run.challenge.level.id,
        'status': 'running',
      });
      await first.retrySave();
      first.dispose();
      final snapshotKey = store.values.keys.singleWhere(
        (key) => key.contains('.run.'),
      );
      const future = '{"schemaVersion":99,"futureRun":true}';
      store.values[snapshotKey] = future;
      final beforeIndex = store.values[ModeRepository.indexKey];
      final modes = controller(store);
      await modes.initialize();
      await modes.resetProgress();
      expect(store.values[snapshotKey], future);
      expect(store.values[ModeRepository.indexKey], beforeIndex);
      expect(modes.saveError, isNotNull);
      expect(modes.isReadOnly, isTrue);
      expect(modes.infiniteHistory, hasLength(1));
      modes.dispose();
    },
  );

  test(
    'future challenge schemas stay immutable and cannot be regenerated',
    () async {
      final store = MemoryModeStore();
      final first = controller(store);
      await first.initialize();
      await first.openInfinite();
      first.dispose();
      final key = store.values.keys.singleWhere(
        (key) => key.contains('.record.'),
      );
      const future = '{"schemaVersion":99,"futureChallenge":true}';
      store.values[key] = future;
      final modes = controller(store);
      await modes.initialize();
      expect(await modes.openInfinite(), isNull);
      expect(modes.isReadOnly, isTrue);
      await modes.resetProgress();
      expect(store.values[key], future);
      modes.dispose();
    },
  );

  test(
    'infinite unlocks sequentially and replays the stored complete challenge',
    () async {
      final store = MemoryModeStore({'snapshot': 'unchanged story snapshot'});
      final worker = FixtureGenerationWorker()..seedOffset = 77;
      final first = controller(store, worker: worker);
      await first.initialize();
      expect(await first.openInfinite(2), isNull);
      expect(first.error, isNotNull);
      final run = (await first.openInfinite(1))!;
      final expected = jsonEncode(run.challenge.toJson());
      expect(run.challenge.seed, worker.requests.last.seed + 77);
      await first.complete(run);
      expect(first.infiniteUnlocked, 2);
      expect(first.infiniteCompleted, {1});
      await first.complete(run);
      expect(first.infiniteUnlocked, 2);
      first.dispose();
      store.reads.clear();

      final replacementWorker = FixtureGenerationWorker()..fail = true;
      final reopened = controller(store, worker: replacementWorker);
      await reopened.initialize();
      expect(reopened.infiniteHistory.single.completed, isTrue);
      expect(store.reads.where((key) => key.contains('.record.')), isEmpty);
      final replay = (await reopened.openInfinite(1))!;
      expect(jsonEncode(replay.challenge.toJson()), expected);
      expect(replacementWorker.requests, isEmpty);
      expect(store.values['snapshot'], 'unchanged story snapshot');
      reopened.dispose();
    },
  );

  test(
    'snapshots resume without attempts and old tokens cannot change progress',
    () async {
      final store = MemoryModeStore();
      final first = controller(store);
      await first.initialize();
      final run = (await first.openDaily('1970-01-01'))!;
      first.recordAttempt(run);
      first.saveRun(run, {
        'levelId': run.challenge.level.id,
        'status': 'running',
        'tick': 89,
      });
      await first.retrySave();
      first.dispose();

      final reopened = controller(store, now: () => DateTime.utc(1970));
      await reopened.initialize();
      final resumed = (await reopened.openDaily('1970-01-01'))!;
      expect(reopened.snapshotFor(resumed)?['tick'], 89);
      expect(reopened.daily.attempts, 1);
      final newer = (await reopened.openDaily('1970-01-01'))!;
      reopened.saveRun(resumed, {
        'levelId': resumed.challenge.level.id,
        'status': 'running',
        'tick': 2,
      });
      reopened.recordAttempt(resumed);
      await reopened.complete(resumed);
      expect(reopened.snapshotFor(newer)?['tick'], 89);
      expect(reopened.daily.completed, isFalse);
      expect(reopened.daily.attempts, 1);
      reopened.recordAttempt(newer);
      expect(reopened.daily.attempts, 2);
      await reopened.complete(newer);
      expect(reopened.daily.completed, isTrue);
      expect(reopened.snapshotFor(newer), isNull);
      reopened.dispose();
    },
  );

  test(
    'UTC date change keeps the new day separate and reset rejects stale completion',
    () async {
      var now = DateTime.utc(1970);
      final store = MemoryModeStore({'snapshot': 'story and settings'});
      final modes = controller(store, now: () => now);
      await modes.initialize();
      final yesterday = (await modes.openDaily())!;
      now = DateTime.utc(1970, 1, 2);
      await modes.complete(yesterday);
      expect(modes.daily.completed, isFalse);
      final run = (await modes.openInfinite())!;
      await modes.resetProgress();
      modes.recordAttempt(run);
      modes.saveRun(run, {
        'levelId': run.challenge.level.id,
        'status': 'running',
      });
      await modes.complete(run);
      expect(modes.infiniteCompleted, isEmpty);
      expect(modes.infiniteUnlocked, 1);
      expect(store.values['snapshot'], 'story and settings');
      modes.dispose();
    },
  );

  test(
    'failed record writes retry before indexing and never discard story',
    () async {
      final store = MemoryModeStore({'snapshot': 'story'});
      final modes = controller(store);
      await modes.initialize();
      store.failWrites = true;
      final run = (await modes.openInfinite())!;
      expect(modes.saveError, isNotNull);
      expect(store.values[ModeRepository.indexKey], isNull);
      modes.recordAttempt(run);
      store.failWrites = false;
      await modes.retrySave();
      expect(modes.saveError, isNull);
      final raw = store.values[ModeRepository.indexKey]!;
      expect(raw, isNot(contains('objects')));
      expect(raw, isNot(contains('solution')));
      final reopened = controller(store);
      await reopened.initialize();
      expect(
        (await reopened.openInfinite())!.challenge.seed,
        run.challenge.seed,
      );
      expect(store.values['snapshot'], 'story');
      reopened.dispose();
      modes.dispose();
    },
  );

  test('future mode schemas remain read only including reset', () async {
    const original = '{"schemaVersion":99,"valuableFutureData":true}';
    final store = MemoryModeStore({
      ModeRepository.indexKey: original,
      'snapshot': 'story',
    });
    final modes = controller(store);
    await modes.initialize();
    expect(modes.notice, isNotNull);
    expect(modes.isReadOnly, isTrue);
    expect(await modes.openInfinite(), isNull);
    await modes.resetProgress();
    await modes.retrySave();
    expect(modes.saveError, isNotNull);
    expect(store.values[ModeRepository.indexKey], original);
    expect(store.values['snapshot'], 'story');
    modes.dispose();
  });

  test(
    'default open resolves the saved frontier after asynchronous initialization',
    () async {
      final store = MemoryModeStore();
      final first = controller(store);
      await first.initialize();
      await first.complete((await first.openInfinite())!);
      first.dispose();
      final reopened = controller(store);
      final next = (await reopened.openInfinite())!;
      expect(next.index, 2);
      reopened.dispose();
    },
  );

  test(
    'recent fingerprints survive process restart without eager record reads',
    () async {
      final store = MemoryModeStore();
      final first = controller(store);
      await first.initialize();
      final run = (await first.openInfinite())!;
      await first.complete(run);
      first.dispose();
      store.reads.clear();
      final worker = FixtureGenerationWorker();
      final reopened = controller(store, worker: worker);
      await reopened.initialize();
      expect(store.reads, [ModeRepository.indexKey]);
      await reopened.openInfinite(2);
      expect(
        worker.requests.single.recent.single['route'],
        run.challenge.fingerprint['route'],
      );
      reopened.dispose();
    },
  );

  test(
    'corrupt mode index and read failures do not damage story and can retry',
    () async {
      final store = MemoryModeStore({
        ModeRepository.indexKey: '{broken',
        'snapshot': 'story',
      });
      final modes = controller(store);
      await modes.initialize();
      expect(modes.notice, isNotNull);
      expect(store.values['snapshot'], 'story');
      modes.dispose();
      store.failReads = true;
      final failed = controller(store);
      await failed.initialize();
      expect(failed.initialized, isFalse);
      expect(failed.error, isNotNull);
      store.failReads = false;
      await failed.initialize();
      expect(failed.initialized, isTrue);
      failed.dispose();
    },
  );

  test(
    'daily archive records persist actual seed and date seed independently',
    () async {
      final store = MemoryModeStore();
      final modes = controller(store, now: () => DateTime.utc(1970, 1, 2));
      await modes.initialize();
      final run = (await modes.openDaily())!;
      modes.recordAttempt(run);
      await modes.complete(run);
      final raw = jsonDecode(store.values[ModeRepository.indexKey]!) as Map;
      final entry = (raw['daily'] as List).single as Map;
      expect(entry['dateSeed'], 1);
      expect(entry['seed'], 1001);
      expect(entry['generatorVersion'], 'g1');
      expect(entry['attempts'], 1);
      expect(modes.daily.completed, isTrue);
      modes.dispose();
    },
  );

  test('difficulty rises through all four infinite bands', () async {
    final store = MemoryModeStore();
    final worker = FixtureGenerationWorker();
    final modes = controller(store, worker: worker);
    await modes.initialize();
    for (var index = 1; index <= 25; index++) {
      final run = (await modes.openInfinite(index))!;
      final expected = index <= 5
          ? Difficulty.easy
          : index <= 12
          ? Difficulty.medium
          : index <= 24
          ? Difficulty.hard
          : Difficulty.expert;
      expect(run.challenge.difficulty, expected, reason: 'index $index');
      await modes.complete(run);
    }
    expect(modes.infiniteUnlocked, 26);
    modes.dispose();
  });
}
