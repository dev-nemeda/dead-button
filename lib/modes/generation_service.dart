import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import '../generation/generated_level.dart';
import '../generation/level_generator.dart' show LevelGenerator;
import '../generation/quality.dart' show LevelSimilarity;

typedef GenerationAssetLoader = Future<String> Function(String path);
typedef GenerationWorkerEntrypoint = void Function(List<Object?> message);

final class GenerationRequest {
  const GenerationRequest({
    required this.seed,
    required this.difficulty,
    this.limits = const GenerationLimits(),
    this.recent = const [],
  });

  final int seed;
  final Difficulty difficulty;
  final GenerationLimits limits;
  final List<Map<String, dynamic>> recent;

  Map<String, dynamic> toJson() => {
    'seed': seed,
    'difficulty': difficulty.name,
    'maxSimulationSteps': limits.maxSimulationSteps,
    'maxTrials': limits.maxTrials,
    'recent': recent,
  };
}

abstract interface class GenerationWorker {
  Future<GenerationResult> generate(GenerationRequest request);
}

/// A fresh isolate per request makes a hard deadline enforceable even when the
/// deterministic operation budget cannot finish on a slow device.
final class IsolateGenerationWorker implements GenerationWorker {
  IsolateGenerationWorker({
    this.timeout = const Duration(seconds: 2),
    GenerationWorkerEntrypoint? entrypoint,
  }) : _entrypoint = entrypoint ?? _generateInIsolate {
    if (timeout <= Duration.zero) throw ArgumentError.value(timeout, 'timeout');
  }

  final Duration timeout;
  final GenerationWorkerEntrypoint _entrypoint;

  @override
  Future<GenerationResult> generate(GenerationRequest request) async {
    final resultPort = ReceivePort();
    final errorPort = ReceivePort();
    final exitPort = ReceivePort();
    final result = Completer<GenerationResult>();
    Isolate? isolate;
    var closed = false;
    Timer? exitTimer;
    final clock = Stopwatch()..start();
    final messages = resultPort.listen((message) {
      if (result.isCompleted) return;
      try {
        final json = Map<String, dynamic>.from(message as Map);
        final rawLevel = json['level'];
        result.complete(
          GenerationResult(
            level: rawLevel == null
                ? null
                : GeneratedLevel.fromJson(
                    Map<String, dynamic>.from(rawLevel as Map),
                  ),
            rejectionReason: json['rejectionReason'] as String?,
            metrics: Map<String, dynamic>.from(json['metrics'] as Map),
          ),
        );
      } on Object catch (error, stack) {
        result.completeError(error, stack);
      }
    });
    final errors = errorPort.listen((message) {
      if (!result.isCompleted) {
        result.completeError(StateError('Generation worker failed: $message'));
      }
    });
    final exits = exitPort.listen((_) {
      // A successful worker sends its result immediately before normal exit.
      exitTimer = Timer(Duration.zero, () {
        if (!result.isCompleted && !closed) {
          result.completeError(
            StateError('Generation worker exited without a result.'),
          );
        }
      });
    });
    // Attach an error handler before spawn: a very early worker error must not
    // become an unhandled asynchronous error while the spawn Future is pending.
    final completed = result.future.then<GenerationResult>((value) => value);
    unawaited(
      completed.then<void>((_) {}, onError: (Object _, StackTrace _) {}),
    );
    try {
      await Isolate.spawn<List<Object?>>(
            _entrypoint,
            [resultPort.sendPort, request.toJson()],
            onError: errorPort.sendPort,
            onExit: exitPort.sendPort,
            errorsAreFatal: true,
          )
          .then((spawned) {
            isolate = spawned;
            if (closed) spawned.kill(priority: Isolate.immediate);
          })
          .timeout(timeout);
      final remaining = timeout - clock.elapsed;
      if (remaining <= Duration.zero) {
        throw TimeoutException('Generation timed out.', timeout);
      }
      return await completed.timeout(remaining);
    } finally {
      closed = true;
      isolate?.kill(priority: Isolate.immediate);
      exitTimer?.cancel();
      resultPort.close();
      errorPort.close();
      exitPort.close();
      await Future.wait([messages.cancel(), errors.cancel(), exits.cancel()]);
    }
  }
}

void _generateInIsolate(List<Object?> message) {
  final reply = message[0] as SendPort;
  final json = Map<String, dynamic>.from(message[1] as Map);
  final result = LevelGenerator().generate(
    seed: json['seed'] as int,
    difficulty: Difficulty.values.byName(json['difficulty'] as String),
    limits: GenerationLimits(
      maxSimulationSteps: json['maxSimulationSteps'] as int,
      maxTrials: json['maxTrials'] as int,
    ),
    recent: (json['recent'] as List)
        .map((value) => Map<String, dynamic>.from(value as Map))
        .toList(),
  );
  reply.send(result.toJson());
}

enum GenerationSource { generated, fallback, dailyCatalog }

final class GenerationOutcome {
  const GenerationOutcome({
    required this.challenge,
    required this.source,
    this.requestedSeed,
    this.dateSeed,
    this.assetPath,
    this.fallbackReason,
  });

  final GeneratedLevel challenge;
  final GenerationSource source;
  final int? requestedSeed, dateSeed;
  final String? assetPath, fallbackReason;
}

final class _GenerationCatalog {
  _GenerationCatalog(this.fallbacks, this.daily);
  final Map<Difficulty, List<String>> fallbacks;
  final List<String> daily;
}

final class GenerationService {
  GenerationService({
    required this.assetLoader,
    GenerationWorker? worker,
    this.maxSeedAttempts = 3,
    this.limits = const GenerationLimits(),
  }) : worker = worker ?? IsolateGenerationWorker() {
    if (maxSeedAttempts < 1 ||
        maxSeedAttempts > 8 ||
        limits.maxSimulationSteps < 1 ||
        limits.maxTrials < 1) {
      throw ArgumentError('Generation requires finite positive limits.');
    }
  }

  // g1 is an archived calendar contract, independent of future generator defaults.
  static const catalogVersion = 'g1';
  static const indexAsset = 'assets/generated/g1/index.json';
  final GenerationAssetLoader assetLoader;
  final GenerationWorker worker;
  final int maxSeedAttempts;
  final GenerationLimits limits;
  Future<_GenerationCatalog>? _catalog;
  final _leaves = <String, GeneratedLevel>{};

  static Difficulty difficultyForIndex(int index) {
    if (index < 1) throw ArgumentError.value(index, 'index');
    return index <= 5
        ? Difficulty.easy
        : index <= 12
        ? Difficulty.medium
        : index <= 24
        ? Difficulty.hard
        : Difficulty.expert;
  }

  Future<GenerationOutcome> infinite({
    required int index,
    List<Map<String, dynamic>> recent = const [],
    List<String> recentFallbackAssets = const [],
  }) async {
    final difficulty = difficultyForIndex(index);
    String reason = 'noSolutionFound';
    int? requestedSeed;
    for (var attempt = 0; attempt < maxSeedAttempts; attempt++) {
      requestedSeed = _seed(index, attempt);
      try {
        final result = await worker.generate(
          GenerationRequest(
            seed: requestedSeed,
            difficulty: difficulty,
            limits: limits,
            recent: recent,
          ),
        );
        final challenge = result.level;
        if (challenge != null &&
            challenge.generatorVersion == LevelGenerator.version &&
            challenge.difficulty == difficulty) {
          return GenerationOutcome(
            challenge: challenge,
            source: GenerationSource.generated,
            requestedSeed: requestedSeed,
          );
        }
        reason = result.rejectionReason ?? 'invalidCandidate';
      } on TimeoutException {
        reason = 'timeout';
      } on Object {
        reason = 'workerError';
      }
    }
    final catalog = await _loadCatalog();
    final paths = catalog.fallbacks[difficulty]!;
    final offset = (index - 1) % paths.length;
    final rotated = List.generate(
      paths.length,
      (i) => paths[(i + offset) % paths.length],
    );
    final recency = <String, int>{
      for (var i = 0; i < recentFallbackAssets.length; i++)
        recentFallbackAssets[i]: i,
    };
    final unused = rotated.where((path) => !recency.containsKey(path));
    final used = rotated.where(recency.containsKey).toList()
      ..sort((a, b) => recency[a]!.compareTo(recency[b]!));
    GenerationOutcome fallback(
      String path,
      GeneratedLevel challenge, {
      required bool reused,
    }) => GenerationOutcome(
      challenge: challenge,
      source: GenerationSource.fallback,
      requestedSeed: requestedSeed,
      assetPath: path,
      fallbackReason: reused ? '$reason;fallbackPoolReused' : reason,
    );
    String? oldestPath;
    GeneratedLevel? oldestChallenge;
    int? oldestRank;
    // The index caps each tier at 32 leaves. Read candidates one by one and stop
    // as soon as both provenance and mechanical similarity allow a fresh choice.
    for (final path in [...unused, ...used]) {
      final challenge = await _loadLeaf(path);
      if (challenge.difficulty != difficulty) {
        throw const FormatException('Fallback difficulty mismatch.');
      }
      final rank = recency[path] ?? -1;
      if (oldestRank == null || rank < oldestRank) {
        oldestRank = rank;
        oldestPath = path;
        oldestChallenge = challenge;
      }
      if (recent.every(
        (fingerprint) =>
            LevelSimilarity.score(fingerprint, challenge.fingerprint) < .90,
      )) {
        return fallback(path, challenge, reused: recency.containsKey(path));
      }
    }
    // A finite archive cannot promise permanent novelty. Keep play available,
    // retaining the already-loaded least recent challenge and explicit provenance.
    return fallback(oldestPath!, oldestChallenge!, reused: true);
  }

  Future<GenerationOutcome> daily(DateTime instant) async {
    final utc = instant.toUtc();
    final midnight = DateTime.utc(utc.year, utc.month, utc.day);
    final ordinal = midnight.difference(DateTime.utc(1970)).inDays;
    final catalog = await _loadCatalog();
    final path = catalog.daily[ordinal % catalog.daily.length];
    return GenerationOutcome(
      challenge: await _loadLeaf(path),
      source: GenerationSource.dailyCatalog,
      dateSeed: ordinal,
      assetPath: path,
    );
  }

  Future<_GenerationCatalog> _loadCatalog() async {
    if (_catalog != null) return _catalog!;
    final loading = _readCatalog();
    _catalog = loading;
    try {
      return await loading;
    } on Object {
      if (identical(_catalog, loading)) _catalog = null;
      rethrow;
    }
  }

  Future<_GenerationCatalog> _readCatalog() async {
    try {
      final json =
          jsonDecode(await assetLoader(indexAsset)) as Map<String, dynamic>;
      if (json['schemaVersion'] != 1 ||
          json['generatorVersion'] != catalogVersion) {
        throw const FormatException('Unknown generated catalog.');
      }
      final fallbacks = Map<String, dynamic>.from(json['fallbacks'] as Map);
      final parsed = <Difficulty, List<String>>{};
      for (final difficulty in Difficulty.values) {
        final paths = (fallbacks[difficulty.name] as List).cast<String>();
        if (paths.isEmpty ||
            paths.length > 32 ||
            paths.toSet().length != paths.length ||
            paths.any((path) => !_validAssetPath(path))) {
          throw const FormatException('Invalid fallback catalog.');
        }
        parsed[difficulty] = List.unmodifiable(paths);
      }
      final daily = (json['daily'] as List).cast<String>();
      if (daily.length != 366 || daily.any((path) => !_validAssetPath(path))) {
        throw const FormatException('Invalid daily catalog.');
      }
      return _GenerationCatalog(
        Map.unmodifiable(parsed),
        List.unmodifiable(daily),
      );
    } on FormatException {
      rethrow;
    } on TypeError {
      throw const FormatException('Malformed generated catalog.');
    }
  }

  Future<GeneratedLevel> _loadLeaf(String path) async {
    if (_leaves.containsKey(path)) return _leaves[path]!;
    final challenge = GeneratedLevel.fromJson(
      jsonDecode(await assetLoader(path)) as Map<String, dynamic>,
    );
    if (challenge.generatorVersion != catalogVersion) {
      throw const FormatException('Archived generator version mismatch.');
    }
    // Keep only a small leaf cache. The archive is never loaded eagerly.
    if (_leaves.length >= 8) _leaves.remove(_leaves.keys.first);
    _leaves[path] = challenge;
    return challenge;
  }

  bool _validAssetPath(String path) =>
      RegExp(
        r'^assets/generated/g1/([a-zA-Z0-9_-]+/)*[a-zA-Z0-9_-]+\.json$',
      ).hasMatch(path) &&
      path != indexAsset;

  int _seed(int index, int attempt) {
    var value =
        ((index * 0x9e3779b9) + attempt * 0x85ebca6b + 0xd34db33f) & 0xffffffff;
    value = ((value ^ (value >> 16)) * 0x7feb352d) & 0xffffffff;
    value = ((value ^ (value >> 15)) * 0x846ca68b) & 0xffffffff;
    return (value ^ (value >> 16)) & 0xffffffff;
  }
}
