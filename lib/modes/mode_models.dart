import '../generation/generated_level.dart';

enum GeneratedMode { infinite, daily }

final class GeneratedRun {
  const GeneratedRun({
    required this.challenge,
    required this.mode,
    this.index,
    this.date,
    required this.token,
  });

  final GeneratedLevel challenge;
  final GeneratedMode mode;
  final int? index;
  final String? date;
  final int token;

  String get key =>
      mode == GeneratedMode.infinite ? 'infinite:$index' : 'daily:$date';
}

final class InfiniteSummary {
  const InfiniteSummary({
    required this.index,
    required this.seed,
    required this.generatorVersion,
    required this.difficulty,
    required this.completed,
  });

  final int index;
  final int seed;
  final String generatorVersion;
  final Difficulty difficulty;
  final bool completed;
}

final class DailySummary {
  const DailySummary({
    required this.date,
    this.completed = false,
    this.attempts = 0,
  });

  final String date;
  final bool completed;
  final int attempts;
}

/// Normalize an instant to the UTC calendar date, independent of locale/DST.
String utcDateKey(DateTime instant) {
  final utc = instant.toUtc();
  return '${utc.year.toString().padLeft(4, '0')}-${utc.month.toString().padLeft(2, '0')}-${utc.day.toString().padLeft(2, '0')}';
}

DateTime parseUtcDate(String value) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    throw const FormatException('Invalid UTC date.');
  }
  final date = DateTime.utc(
    int.parse(value.substring(0, 4)),
    int.parse(value.substring(5, 7)),
    int.parse(value.substring(8, 10)),
  );
  if (utcDateKey(date) != value) {
    throw const FormatException('Invalid UTC date.');
  }
  return date;
}
