import 'package:crossword_domain/src/model/puzzle_progress.dart';

/// Persistence of the player's progress.
abstract interface class ProgressRepository {
  /// Progress in [puzzleId], or `null` if never started.
  Future<PuzzleProgress?> load(String puzzleId);

  /// Saves [progress], replacing any previous state of the same puzzle.
  Future<void> save(PuzzleProgress progress);

  /// Progress of every started puzzle.
  Future<List<PuzzleProgress>> all();
}
