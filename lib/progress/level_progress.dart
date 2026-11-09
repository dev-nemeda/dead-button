enum LevelAvailability { locked, available, completed }

final class LevelProgress {
  const LevelProgress(this.completed);

  final Set<String> completed;

  LevelAvailability availability(String id, {bool implemented = true}) {
    if (!implemented) return LevelAvailability.locked;
    return completed.contains(id)
        ? LevelAvailability.completed
        : LevelAvailability.available;
  }
}
