import 'package:crossword_domain/src/model/puzzle.dart';
import 'package:crossword_domain/src/model/puzzle_progress.dart';
import 'package:crossword_domain/src/ports/clock.dart';
import 'package:crossword_domain/src/usecases/progress_update.dart';

/// Reveals a whole entry as a hint. Call it only after the `HintPolicy`
/// granted the hint.
final class RevealEntry {
  /// Creates the use case.
  const new(this._clock);

  final Clock _clock;

  /// Writes and locks every square of [entryId] and counts one hint. Does
  /// nothing if the entry is already fully revealed or the puzzle is
  /// completed. Throws an [ArgumentError] if the entry does not exist.
  ProgressUpdate call(Puzzle puzzle, PuzzleProgress progress, String entryId) {
    ensureSamePuzzle(puzzle, progress);
    final entry = puzzle.entryById(entryId);
    if (progress.isCompleted ||
        entry.positions.every(progress.revealed.contains)) {
      return ProgressUpdate(progress);
    }
    final updated = progress.copyWith(
      filled: {
        ...progress.filled,
        for (final p in entry.positions) p: puzzle.solutionAt(p),
      },
      revealed: {...progress.revealed, ...entry.positions},
      wrong: {...progress.wrong}..removeAll(entry.positions),
      hintsUsed: progress.hintsUsed + 1,
    );
    return completeIfSolved(puzzle, updated, _clock);
  }
}
