enum LevelAvailability { locked, available, completed }

final class LevelProgress {
  const LevelProgress(this.completed, {this.unlocked});

  final Set<String> completed;
  final Set<String>? unlocked;

  LevelAvailability availability(String id, {bool implemented = true}) {
    if (!implemented) return LevelAvailability.locked;
    if (!completed.contains(id) &&
        unlocked != null &&
        !unlocked!.contains(id)) {
      return LevelAvailability.locked;
    }
    return completed.contains(id)
        ? LevelAvailability.completed
        : LevelAvailability.available;
  }
}
