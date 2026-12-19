import 'package:crossword_domain/src/model/entry.dart';
import 'package:crossword_domain/src/model/puzzle.dart';
import 'package:crossword_domain/src/model/puzzle_progress.dart';
import 'package:crossword_domain/src/usecases/progress_update.dart';
import 'package:meta/meta.dart';

/// Counts of a puzzle's progress, for progress bars and the catalog.
@immutable
final class ProgressSummary {
  /// Creates a summary.
  const new({
    required this.totalCells,
    required this.filledCells,
    required this.correctCells,
    required this.solvedEntryIds,
    required this.isSolved,
  });

  /// Letter squares in the puzzle.
  final int totalCells;

  /// Squares with any letter.
  final int filledCells;

  /// Squares with the right letter.
  final int correctCells;

  /// Entries whose squares all hold the right letter.
  final Set<String> solvedEntryIds;

  /// Whether every square holds the right letter.
  final bool isSolved;

  /// Share of filled squares, from 0 to 1.
  double get filledFraction => totalCells == 0 ? 0 : filledCells / totalCells;

  @override
  bool operator ==(Object other) =>
      other is ProgressSummary &&
      other.totalCells == totalCells &&
      other.filledCells == filledCells &&
      other.correctCells == correctCells &&
      other.isSolved == isSolved &&
      other.solvedEntryIds.length == solvedEntryIds.length &&
      other.solvedEntryIds.containsAll(solvedEntryIds);

  @override
  int get hashCode => Object.hash(
    totalCells,
    filledCells,
    correctCells,
    isSolved,
    Object.hashAllUnordered(solvedEntryIds),
  );

  @override
  String toString() =>
      'ProgressSummary($filledCells/$totalCells filled, '
      '$correctCells correct, solved: $isSolved)';
}

/// Summarizes a player's progress in a puzzle.
final class ComputeProgress {
  /// Creates the use case.
  const new();

  /// Counts filled and correct squares and solved entries.
  ProgressSummary call(Puzzle puzzle, PuzzleProgress progress) {
    ensureSamePuzzle(puzzle, progress);
    var filled = 0;
    var correct = 0;
    for (final position in puzzle.letterPositions) {
      final letter = progress.filled[position];
      if (letter == null) continue;
      filled++;
      if (letter == puzzle.solutionAt(position)) correct++;
    }
    bool solved(Entry e) =>
        e.positions.every((p) => progress.filled[p] == puzzle.solutionAt(p));
    return ProgressSummary(
      totalCells: puzzle.letterCount,
      filledCells: filled,
      correctCells: correct,
      solvedEntryIds: {
        for (final e in puzzle.entries)
          if (solved(e)) e.id,
      },
      isSolved: correct == puzzle.letterCount,
    );
  }
}
