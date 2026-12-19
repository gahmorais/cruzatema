import 'package:crossword_domain/src/model/position.dart';
import 'package:crossword_domain/src/model/puzzle.dart';
import 'package:crossword_domain/src/model/puzzle_progress.dart';
import 'package:crossword_domain/src/ports/clock.dart';
import 'package:crossword_domain/src/usecases/progress_update.dart';

/// Reveals one letter as a hint. Call it only after the `HintPolicy`
/// granted the hint.
final class RevealLetter {
  /// Creates the use case.
  const new(this._clock);

  final Clock _clock;

  /// Writes the right letter at [position], locks the square and counts one
  /// hint. Does nothing on squares already revealed or on completed
  /// puzzles. Throws an [ArgumentError] if [position] is not a letter
  /// square.
  ProgressUpdate call(
    Puzzle puzzle,
    PuzzleProgress progress,
    Position position,
  ) {
    ensureSamePuzzle(puzzle, progress);
    ensureLetterCell(puzzle, position);
    if (progress.isCompleted || progress.revealed.contains(position)) {
      return ProgressUpdate(progress);
    }
    final updated = progress.copyWith(
      filled: {...progress.filled, position: puzzle.solutionAt(position)},
      revealed: {...progress.revealed, position},
      wrong: {...progress.wrong}..remove(position),
      hintsUsed: progress.hintsUsed + 1,
    );
    return completeIfSolved(puzzle, updated, _clock);
  }
}
