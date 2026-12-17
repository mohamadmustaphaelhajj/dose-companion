/// Timings for the phone check screen (spec 17). Kept in memory for this
/// run of the app only; nothing is saved or sent.
abstract final class Benchmarks {
  /// Started first thing in `main`.
  static final launch = Stopwatch();

  /// From `main` to the first frame of the home screen, once per run.
  static Duration? coldStart;

  /// Live bottle checks this run: camera open to an agreed reading.
  static final bottleChecks = <Duration>[];

  /// Live bottle checks this run: tapping the button to the camera running.
  static final cameraStarts = <Duration>[];

  static void markFirstFrame() {
    if (coldStart != null || !launch.isRunning) return;
    coldStart = launch.elapsed;
    launch.stop();
  }

  static void reset() {
    launch
      ..stop()
      ..reset();
    coldStart = null;
    bottleChecks.clear();
    cameraStarts.clear();
  }
}

/// The middle value, or null for none.
Duration? median(List<Duration> values) {
  if (values.isEmpty) return null;
  final sorted = [...values]..sort();
  return sorted[sorted.length ~/ 2];
}
