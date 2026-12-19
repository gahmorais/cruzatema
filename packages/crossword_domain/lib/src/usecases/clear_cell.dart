import 'package:crossword_domain/src/model/position.dart';
import 'package:crossword_domain/src/model/puzzle.dart';
import 'package:crossword_domain/src/model/puzzle_progress.dart';
import 'package:crossword_domain/src/usecases/progress_update.dart';

/// Erases the letter in a square.
final class ClearCell {
  /// Creates the use case.
  const new();

  /// Erases [position]. Does nothing on empty or revealed squares or on
  /// completed puzzles. Throws an [ArgumentError] if [position] is not a
  /// letter square.
  ProgressUpdate call(
    Puzzle puzzle,
    PuzzleProgress progress,
    Position position,
  ) {
    ensureSamePuzzle(puzzle, progress);
    ensureLetterCell(puzzle, position);
    if (progress.isCompleted ||
        progress.revealed.contains(position) ||
        !progress.filled.containsKey(position)) {
      return ProgressUpdate(progress);
    }
    return ProgressUpdate(
      progress.copyWith(
        filled: {...progress.filled}..remove(position),
        wrong: {...progress.wrong}..remove(position),
      ),
    );
  }
}
