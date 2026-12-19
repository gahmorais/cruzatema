import 'package:crossword_domain/src/model/puzzle.dart';
import 'package:crossword_domain/src/model/puzzle_progress.dart';
import 'package:crossword_domain/src/usecases/progress_update.dart';

/// Marks the wrong letters of one entry.
final class CheckEntry {
  /// Creates the use case.
  const new();

  /// Adds the filled squares of [entryId] that hold a wrong letter to
  /// `wrong`, and removes the ones that are right. Empty squares are not
  /// marked. Throws an [ArgumentError] if the entry does not exist.
  ProgressUpdate call(Puzzle puzzle, PuzzleProgress progress, String entryId) {
    ensureSamePuzzle(puzzle, progress);
    final entry = puzzle.entryById(entryId);
    if (progress.isCompleted) return ProgressUpdate(progress);
    final wrong = {...progress.wrong};
    for (final position in entry.positions) {
      final letter = progress.filled[position];
      if (letter != null && letter != puzzle.solutionAt(position)) {
        wrong.add(position);
      } else {
        wrong.remove(position);
      }
    }
    return ProgressUpdate(progress.copyWith(wrong: wrong));
  }
}
