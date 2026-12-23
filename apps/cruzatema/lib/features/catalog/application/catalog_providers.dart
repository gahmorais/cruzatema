import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/app/ports.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'catalog_providers.g.dart';

/// A theme with its puzzles, in display order.
typedef ThemeEntry = ({PuzzleTheme theme, List<PuzzleSummary> puzzles});

/// Every theme with its puzzles.
@riverpod
Future<List<ThemeEntry>> catalog(Ref ref) async {
  final repository = ref.watch(puzzleRepositoryProvider);
  return [
    for (final theme in await repository.themes())
      (theme: theme, puzzles: await repository.puzzlesOf(theme.id)),
  ];
}

/// Every saved progress. Screens invalidate it when they come back from a
/// puzzle, so statuses stay current.
@riverpod
Future<Map<ProgressKey, PuzzleProgress>> savedProgress(Ref ref) =>
    ref.watch(progressRepositoryProvider).all();

/// Where the player is in a puzzle.
sealed class PuzzleStatus {
  const new();

  /// The status of [key] in [saved].
  factory of(Map<ProgressKey, PuzzleProgress> saved, ProgressKey key) {
    final progress = saved[key];
    if (progress == null) return const NotStarted();
    if (progress.isCompleted) return Completed(progress.elapsed);
    return const InProgress();
  }
}

/// Never played.
final class NotStarted extends PuzzleStatus {
  /// Creates the status.
  const new();
}

/// Started, not solved.
final class InProgress extends PuzzleStatus {
  /// Creates the status.
  const new();
}

/// Solved in [elapsed].
final class Completed extends PuzzleStatus {
  /// Creates the status.
  const new(this.elapsed);

  /// Play time.
  final Duration elapsed;
}
