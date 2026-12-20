import 'package:crossword_domain/crossword_domain.dart';
import 'package:meta/meta.dart';

/// What is being played: a puzzle from its theme, or the daily challenge
/// of a given day (which keeps its own progress, see [ProgressKey]).
@immutable
final class PlaySession {
  /// Plays [puzzleId] from its theme.
  const new theme(this.puzzleId) : day = null;

  /// Plays [puzzleId] as the daily challenge of [day] (`YYYY-MM-DD`).
  const new daily(this.puzzleId, String this.day);

  /// Puzzle played.
  final String puzzleId;

  /// Day of a daily challenge, or `null`.
  final String? day;

  /// Where this session's progress is stored.
  ProgressKey get progressKey => day == null
      ? ProgressKey.puzzle(puzzleId)
      : ProgressKey.daily(puzzleId, day!);

  @override
  bool operator ==(Object other) =>
      other is PlaySession && other.puzzleId == puzzleId && other.day == day;

  @override
  int get hashCode => Object.hash(puzzleId, day);

  @override
  String toString() => 'PlaySession($puzzleId, $day)';
}
