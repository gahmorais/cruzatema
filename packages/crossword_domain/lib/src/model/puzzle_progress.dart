import 'package:crossword_domain/src/model/position.dart';
import 'package:crossword_domain/src/util/collections.dart';
import 'package:meta/meta.dart';

/// The player's state in one puzzle.
@immutable
final class PuzzleProgress {
  /// Creates a progress snapshot. Collections are copied and made
  /// unmodifiable.
  new({
    required this.puzzleId,
    Map<Position, String> filled = const {},
    Set<Position> revealed = const {},
    Set<Position> wrong = const {},
    this.hintsUsed = 0,
    this.elapsed = Duration.zero,
    this.completedAt,
  }) : filled = Map.unmodifiable(filled),
       revealed = Set.unmodifiable(revealed),
       wrong = Set.unmodifiable(wrong);

  /// Id of the puzzle.
  final String puzzleId;

  /// Letters typed or revealed, by square.
  final Map<Position, String> filled;

  /// Squares revealed by hints; they are locked.
  final Set<Position> revealed;

  /// Squares marked wrong by the last check, until changed.
  final Set<Position> wrong;

  /// Number of hints used.
  final int hintsUsed;

  /// Play time so far.
  final Duration elapsed;

  /// When the puzzle was solved, or `null` while unsolved.
  final DateTime? completedAt;

  /// Whether the puzzle was solved. A solved puzzle no longer changes.
  bool get isCompleted => completedAt != null;

  /// Letter at [position], or `null` if empty.
  String? letterAt(Position position) => filled[position];

  /// Returns a copy with the given fields replaced.
  PuzzleProgress copyWith({
    Map<Position, String>? filled,
    Set<Position>? revealed,
    Set<Position>? wrong,
    int? hintsUsed,
    Duration? elapsed,
    DateTime? completedAt,
  }) => PuzzleProgress(
    puzzleId: puzzleId,
    filled: filled ?? this.filled,
    revealed: revealed ?? this.revealed,
    wrong: wrong ?? this.wrong,
    hintsUsed: hintsUsed ?? this.hintsUsed,
    elapsed: elapsed ?? this.elapsed,
    completedAt: completedAt ?? this.completedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is PuzzleProgress &&
      other.puzzleId == puzzleId &&
      mapEquals(other.filled, filled) &&
      setEquals(other.revealed, revealed) &&
      setEquals(other.wrong, wrong) &&
      other.hintsUsed == hintsUsed &&
      other.elapsed == elapsed &&
      other.completedAt == completedAt;

  @override
  int get hashCode => Object.hash(
    puzzleId,
    mapHash(filled),
    Object.hashAllUnordered(revealed),
    Object.hashAllUnordered(wrong),
    hintsUsed,
    elapsed,
    completedAt,
  );

  @override
  String toString() =>
      'PuzzleProgress($puzzleId, filled: ${filled.length}, '
      'hints: $hintsUsed, completed: $isCompleted)';
}
