/// Converts frame durations to whole 1/60 s steps without discarding elapsed time.
final class FixedStepClock {
  static const ticksPerSecond = 60;
  static const stepSeconds = 1 / ticksPerSecond;
  double _remainderTicks = 0;

  void advance(double elapsedSeconds, void Function() step) {
    if (!elapsedSeconds.isFinite || elapsedSeconds < 0) {
      throw ArgumentError.value(elapsedSeconds, 'elapsedSeconds');
    }
    _remainderTicks += elapsedSeconds * ticksPerSecond;
    final ticks = (_remainderTicks + 1e-9).floor();
    _remainderTicks -= ticks;
    for (var i = 0; i < ticks; i++) {
      step();
    }
  }

  void reset() => _remainderTicks = 0;
}
