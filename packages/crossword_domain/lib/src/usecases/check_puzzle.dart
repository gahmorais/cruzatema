import 'package:crossword_domain/src/model/puzzle.dart';
import 'package:crossword_domain/src/model/puzzle_progress.dart';
import 'package:crossword_domain/src/usecases/progress_update.dart';

/// Marks the wrong letters of the whole grid.
final class CheckPuzzle {
  /// Creates the use case.
  const new();

  /// Sets `wrong` to every filled square that holds a wrong letter. Empty
  /// squares are not marked. Does nothing on completed puzzles.
  ProgressUpdate call(Puzzle puzzle, PuzzleProgress progress) {
    ensureSamePuzzle(puzzle, progress);
    if (progress.isCompleted) return ProgressUpdate(progress);
    return ProgressUpdate(
      progress.copyWith(
        wrong: {
          for (final p in puzzle.letterPositions)
            if (progress.filled[p] case final letter?
                when letter != puzzle.solutionAt(p))
              p,
        },
      ),
    );
  }
}
