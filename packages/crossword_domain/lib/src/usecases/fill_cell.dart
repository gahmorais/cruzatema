import 'package:crossword_domain/src/model/normalized_answer.dart';
import 'package:crossword_domain/src/model/position.dart';
import 'package:crossword_domain/src/model/puzzle.dart';
import 'package:crossword_domain/src/model/puzzle_progress.dart';
import 'package:crossword_domain/src/ports/clock.dart';
import 'package:crossword_domain/src/usecases/progress_update.dart';

/// Writes a letter in a square, completing the puzzle if it was the last
/// one missing.
final class FillCell {
  /// Creates the use case.
  const new(this._clock);

  final Clock _clock;

  /// Writes [letter] (normalized, so `ç` becomes `C`) at [position].
  ///
  /// Does nothing on revealed squares or completed puzzles. Throws an
  /// [ArgumentError] if [position] is not a letter square or [letter] is
  /// not exactly one letter.
  ProgressUpdate call(
    Puzzle puzzle,
    PuzzleProgress progress,
    Position position,
    String letter,
  ) {
    ensureSamePuzzle(puzzle, progress);
    ensureLetterCell(puzzle, position);
    final normalized =
        NormalizedAnswer.normalizeLetter(letter) ??
        (throw ArgumentError.value(letter, 'letter', 'not a single letter'));
    if (progress.isCompleted || progress.revealed.contains(position)) {
      return ProgressUpdate(progress);
    }
    final updated = progress.copyWith(
      filled: {...progress.filled, position: normalized},
      wrong: {...progress.wrong}..remove(position),
    );
    return completeIfSolved(puzzle, updated, _clock);
  }
}
