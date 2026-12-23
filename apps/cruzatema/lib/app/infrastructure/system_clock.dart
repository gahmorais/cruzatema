import 'package:crossword_domain/crossword_domain.dart';

/// [Clock] backed by the device time.
final class SystemClock implements Clock {
  /// Creates the clock.
  const new();

  @override
  DateTime now() => DateTime.now();
}
