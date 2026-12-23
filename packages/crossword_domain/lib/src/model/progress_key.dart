import 'package:meta/meta.dart';

/// Where a [puzzleId]'s progress is stored: its own progress, or one daily
/// challenge attempt.
///
/// The daily pool is fixed, so a puzzle comes back as the daily challenge
/// on other days and may also be played from its theme. Each daily attempt
/// therefore has its own progress, keyed by the local day.
@immutable
final class ProgressKey {
  /// The puzzle's own progress (played from its theme).
  const new puzzle(this.puzzleId) : day = null;

  /// The daily challenge attempt of [day] (`YYYY-MM-DD`).
  const new daily(this.puzzleId, String this.day);

  /// Puzzle played.
  final String puzzleId;

  /// Local day of a daily attempt (`YYYY-MM-DD`), or `null`.
  final String? day;

  /// Whether this is a daily challenge attempt.
  bool get isDaily => day != null;

  @override
  bool operator ==(Object other) =>
      other is ProgressKey && other.puzzleId == puzzleId && other.day == day;

  @override
  int get hashCode => Object.hash(puzzleId, day);

  @override
  String toString() =>
      day == null ? 'ProgressKey($puzzleId)' : 'ProgressKey($puzzleId @ $day)';
}
