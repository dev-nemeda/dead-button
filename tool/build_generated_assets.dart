import 'dart:convert';
import 'dart:io';

import 'package:dead_button/generation/level_generator.dart';

void main(List<String> args) {
  final verifyOnly = args.contains('--verify');
  const generator = LevelGenerator.forVersion('g1');
  final directory = Directory('assets/generated/g1');
  final existingIndex = File('${directory.path}/index.json');
  if ((!verifyOnly && existingIndex.existsSync()) ||
      (verifyOnly && !existingIndex.existsSync())) {
    stderr.writeln(
      'g1 is an immutable archive. Use --verify to compare existing files; create a new version for changes.',
    );
    exitCode = 64;
    return;
  }
  directory.createSync(recursive: true);
  void store(String path, String content) {
    final file = File(path);
    if (verifyOnly) {
      if (!file.existsSync() || file.readAsStringSync() != content) {
        throw StateError('Archived g1 content changed: $path');
      }
    } else {
      file.writeAsStringSync(content);
    }
  }

  final daily = <String>[];
  final fallbacks = <String, List<String>>{
    for (final d in Difficulty.values) d.name: [],
  };
  final recent = <Map<String, dynamic>>[];
  final rejected = <String, int>{};
  var seed = 0x22000000;
  var attempts = 0;
  final watch = Stopwatch()..start();
  while (daily.length < 366 && attempts < 20000) {
    final difficulty = Difficulty.values[daily.length % 4];
    final result = generator.generate(
      seed: seed++,
      difficulty: difficulty,
      recent: recent,
    );
    attempts++;
    if (result.level case final level?) {
      final path =
          '${directory.path}/level-${daily.length.toString().padLeft(3, '0')}.json';
      store(path, '${jsonEncode(level.toJson())}\n');
      daily.add(path);
      if (fallbacks[difficulty.name]!.length < 32) {
        fallbacks[difficulty.name]!.add(path);
      }
      recent.add(level.fingerprint);
      if (recent.length > 8) recent.removeAt(0);
    } else {
      rejected.update(
        result.rejectionReason ?? 'unknown',
        (v) => v + 1,
        ifAbsent: () => 1,
      );
    }
  }
  if (daily.length != 366) {
    throw StateError(
      'Only${daily.length} validated daily tasks found in$attempts attempts',
    );
  }
  final index = {
    'schemaVersion': 1,
    'generatorVersion': 'g1',
    'dailyPolicy': 'utc-epoch-day-mod366-g1',
    'fallbacks': fallbacks,
    'daily': daily,
  };
  store(
    '${directory.path}/index.json',
    '${const JsonEncoder.withIndent('  ').convert(index)}\n',
  );
  final report = {
    'attempts': attempts,
    'accepted': daily.length,
    'rejected': rejected,
    'elapsedMicros': watch.elapsedMicroseconds,
    'generatorVersion': 'g1',
    'verificationOnly': verifyOnly,
    'fallbacks': fallbacks.map((k, v) => MapEntry(k, v.length)),
  };
  final out = File('build/reports/generated-assets.json')
    ..parent.createSync(recursive: true);
  out.writeAsStringSync('${jsonEncode(report)}\n');
  stdout.writeln(jsonEncode(report));
}
