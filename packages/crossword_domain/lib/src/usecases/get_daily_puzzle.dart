import 'package:crossword_domain/src/model/puzzle.dart';
import 'package:crossword_domain/src/ports/clock.dart';
import 'package:crossword_domain/src/ports/puzzle_repository.dart';
import 'package:crossword_domain/src/util/fnv.dart';

/// Picks today's puzzle offline:
/// `pool[fnv1a32(local YYYY-MM-DD) % pool.length]`.
///
/// Growing or reordering the pool changes which puzzle each date gets, so
/// the pool only changes in new app versions.
final class GetDailyPuzzle {
  /// Creates the use case.
  const new(this._repository, this._clock);

  final PuzzleRepository _repository;
  final Clock _clock;

  /// Loads the puzzle of the current local date. Throws a [StateError] if
  /// the daily pool is empty.
  Future<Puzzle> call() async {
    final pool = await _repository.dailyPool();
    if (pool.isEmpty) throw StateError('Daily pool is empty');
    return await _repository.byId(pool[indexFor(_clock.now(), pool.length)]);
  }

  /// Index in a pool of [poolLength] for the local calendar day of [date].
  static int indexFor(DateTime date, int poolLength) {
    if (poolLength <= 0) {
      throw ArgumentError.value(poolLength, 'poolLength', 'must be positive');
    }
    return fnv1a32(dateKey(date)) % poolLength;
  }

  /// [date] as `YYYY-MM-DD`, using its own (local) calendar fields.
  static String dateKey(DateTime date) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${date.year.toString().padLeft(4, '0')}-'
        '${two(date.month)}-${two(date.day)}';
  }
}
