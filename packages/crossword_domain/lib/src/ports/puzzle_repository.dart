import 'package:crossword_domain/src/model/puzzle.dart';
import 'package:crossword_domain/src/model/puzzle_summary.dart';
import 'package:crossword_domain/src/model/puzzle_theme.dart';

/// Read access to the bundled puzzle content.
abstract interface class PuzzleRepository {
  /// All themes, in display order.
  Future<List<PuzzleTheme>> themes();

  /// Puzzles of [themeId], in display order.
  Future<List<PuzzleSummary>> puzzlesOf(String themeId);

  /// The full puzzle [puzzleId]; throws if it does not exist.
  Future<Puzzle> byId(String puzzleId);

  /// Ids of the fixed daily-challenge pool, in a stable order.
  Future<List<String>> dailyPool();
}
