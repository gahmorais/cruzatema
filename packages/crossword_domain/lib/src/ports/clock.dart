/// Source of the current time, injectable for tests.
abstract interface class Clock {
  /// The current local date and time.
  DateTime now();
}
