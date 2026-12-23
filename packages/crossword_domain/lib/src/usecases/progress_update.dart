import 'package:crossword_domain/src/events/domain_event.dart';
import 'package:crossword_domain/src/model/position.dart';
import 'package:crossword_domain/src/model/puzzle.dart';
import 'package:crossword_domain/src/model/puzzle_progress.dart';
import 'package:crossword_domain/src/ports/clock.dart';
import 'package:crossword_domain/src/usecases/check_puzzle.dart';
import 'package:meta/meta.dart';

/// Result of a use case that changes progress: the new state and the events
/// it raised (for example [PuzzleCompleted]).
@immutable
final class ProgressUpdate {
  /// Creates an update.
  const new(this.progress, [this.events = const []]);

  /// The progress after the change.
  final PuzzleProgress progress;

  /// Events raised by the change, in order.
  final List<DomainEvent> events;

  @override
  bool operator ==(Object other) =>
      other is ProgressUpdate &&
      other.progress == progress &&
      other.events.length == events.length &&
      Iterable<int>.generate(events.length)
          .every((i) => other.events[i] == events[i]);

  @override
  int get hashCode => Object.hash(progress, Object.hashAll(events));
}

/// Throws an [ArgumentError] if [progress] belongs to another puzzle.
void ensureSamePuzzle(Puzzle puzzle, PuzzleProgress progress) {
  if (progress.puzzleId != puzzle.id) {
    throw ArgumentError(
      'Progress of ${progress.puzzleId} used with puzzle ${puzzle.id}',
    );
  }
}

/// Whether every letter square of [puzzle] holds the right letter.
bool isSolved(Puzzle puzzle, PuzzleProgress progress) =>
    progress.filled.length >= puzzle.letterCount &&
    puzzle.letterPositions.every(
      (p) => progress.filled[p] == puzzle.solutionAt(p),
    );

/// Whether every letter square of [puzzle] holds a letter, right or wrong.
bool isFilled(Puzzle puzzle, PuzzleProgress progress) =>
    progress.filled.length >= puzzle.letterCount &&
    puzzle.letterPositions.every(progress.filled.containsKey);

/// Marks [progress] as completed and raises [PuzzleCompleted] if the puzzle
/// became solved.
///
/// If every square is filled but some letters are wrong, marks all the wrong
/// letters of the grid instead ([CheckPuzzle]): without it, a wrong letter in
/// a square that crosses no other entry leaves the player with a full grid
/// and no clue of what is missing. Otherwise returns [progress] unchanged.
ProgressUpdate completeIfSolved(
  Puzzle puzzle,
  PuzzleProgress progress,
  Clock clock,
) {
  if (progress.isCompleted) return ProgressUpdate(progress);
  if (!isSolved(puzzle, progress)) {
    if (!isFilled(puzzle, progress)) return ProgressUpdate(progress);
    return const CheckPuzzle()(puzzle, progress);
  }
  final completed = progress.copyWith(completedAt: clock.now());
  return ProgressUpdate(completed, [
    PuzzleCompleted(
      puzzle.id,
      elapsed: completed.elapsed,
      hintsUsed: completed.hintsUsed,
    ),
  ]);
}

/// Throws an [ArgumentError] if [position] is not a letter square.
void ensureLetterCell(Puzzle puzzle, Position position) {
  if (!puzzle.isLetter(position)) {
    throw ArgumentError.value(position, 'position', 'not a letter cell');
  }
}
