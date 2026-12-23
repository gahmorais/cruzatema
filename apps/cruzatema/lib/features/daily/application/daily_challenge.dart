import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/app/ports.dart';
import 'package:cruzatema/features/catalog/application/catalog_providers.dart';
import 'package:cruzatema/features/play/application/play_session.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'daily_challenge.g.dart';

/// Today's challenge and the player's streak.
typedef DailyChallenge = ({
  Puzzle puzzle,
  PlaySession session,
  DateTime date,
  PuzzleStatus status,
  DailyStreak streak,
});

/// The challenge of the current local day (offline: picked from the fixed
/// pool by date), with the status of today's attempt and the streak.
@riverpod
Future<DailyChallenge> dailyChallenge(Ref ref) async {
  final clock = ref.watch(clockProvider);
  final now = clock.now();
  final day = GetDailyPuzzle.dateKey(now);
  final puzzle = await GetDailyPuzzle(
    ref.watch(puzzleRepositoryProvider),
    clock,
  )();
  final saved = await ref.watch(savedProgressProvider.future);
  final session = PlaySession.daily(puzzle.id, day);
  return (
    puzzle: puzzle,
    session: session,
    date: now,
    status: PuzzleStatus.of(saved, session.progressKey),
    streak: const ComputeDailyStreak()([
      for (final MapEntry(:key, :value) in saved.entries)
        if (key.isDaily && value.isCompleted) key.day!,
    ], now),
  );
}
