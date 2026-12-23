import 'package:crossword_domain/src/model/progress_key.dart';
import 'package:crossword_domain/src/model/puzzle_progress.dart';

/// Persistence of the player's progress.
abstract interface class ProgressRepository {
  /// Progress stored under [key], or `null` if never started.
  Future<PuzzleProgress?> load(ProgressKey key);

  /// Saves [progress] under [key], replacing any previous state.
  Future<void> save(ProgressKey key, PuzzleProgress progress);

  /// Every stored progress, by key.
  Future<Map<ProgressKey, PuzzleProgress>> all();
}
