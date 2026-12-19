import 'package:crossword_domain/crossword_domain.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';
import 'support/fixtures.dart';

void main() {
  group('GetDailyPuzzle', () {
    test('formats the local date', () {
      expect(
        GetDailyPuzzle.dateKey(DateTime(2026, 1, 5, 23, 59)),
        '2026-01-05',
      );
      expect(GetDailyPuzzle.dateKey(DateTime(987, 12, 31)), '0987-12-31');
    });

    test('index is fnv1a32 of the date modulo the pool', () {
      final date = DateTime(2026, 12, 19, 8);
      expect(GetDailyPuzzle.indexFor(date, 7), fnv1a32('2026-12-19') % 7);
      expect(
        GetDailyPuzzle.indexFor(DateTime(2026, 12, 19, 23, 59), 7),
        GetDailyPuzzle.indexFor(date, 7),
      );
      expect(() => GetDailyPuzzle.indexFor(date, 0), throwsArgumentError);
    });

    test('spreads a year of days over the pool', () {
      final seen = <int>{};
      for (var d = 0; d < 365; d++) {
        seen.add(
          GetDailyPuzzle.indexFor(DateTime(2026).add(Duration(days: d)), 10),
        );
      }
      expect(seen.length, 10);
    });

    test('loads the puzzle of today', () async {
      final pool = ['p0', 'p1', 'p2', 'p3', 'p4'];
      final now = DateTime(2026, 12, 19);
      final expectedId = pool[GetDailyPuzzle.indexFor(now, pool.length)];
      final repository = FakePuzzleRepository(
        puzzles: {expectedId: americanas(id: expectedId)},
        pool: pool,
      );
      final puzzle = await GetDailyPuzzle(repository, FakeClock(now))();
      expect(puzzle.id, expectedId);
      expect(repository.requested, [expectedId]);
    });

    test('fails on an empty pool', () {
      final use = GetDailyPuzzle(
        FakePuzzleRepository(),
        FakeClock(DateTime(2026)),
      );
      expect(use(), throwsStateError);
    });
  });

  group('events', () {
    test('value equality', () {
      expect(const PuzzleStarted('p'), equals(const PuzzleStarted('p')));
      expect(const PuzzleStarted('p'), isNot(equals(const PuzzleStarted('q'))));
      expect(
        const PuzzleStarted('p').hashCode,
        const PuzzleStarted('p').hashCode,
      );

      const hint = HintRequested('p', HintKind.letter);
      expect(hint, equals(const HintRequested('p', HintKind.letter)));
      expect(hint, isNot(equals(const HintRequested('p', HintKind.entry))));
      expect(hint.hashCode, const HintRequested('p', HintKind.letter).hashCode);

      const done = PuzzleCompleted(
        'p',
        elapsed: Duration(seconds: 1),
        hintsUsed: 0,
      );
      expect(
        done,
        equals(
          const PuzzleCompleted(
            'p',
            elapsed: Duration(seconds: 1),
            hintsUsed: 0,
          ),
        ),
      );
      expect(
        done,
        isNot(
          equals(
            const PuzzleCompleted(
              'p',
              elapsed: Duration(seconds: 1),
              hintsUsed: 2,
            ),
          ),
        ),
      );
      expect(
        done.hashCode,
        const PuzzleCompleted(
          'p',
          elapsed: Duration(seconds: 1),
          hintsUsed: 0,
        ).hashCode,
      );
      expect(done, isNot(equals(const PuzzleStarted('p'))));
    });
  });

  group('hint decisions', () {
    test('value equality', () {
      const granted = HintGranted(HintSource.freeQuota);
      expect(granted, equals(const HintGranted(HintSource.freeQuota)));
      expect(granted, isNot(equals(const HintGranted(HintSource.rewardedAd))));
      expect(
        granted.hashCode,
        const HintGranted(HintSource.freeQuota).hashCode,
      );

      const denied = HintDenied(HintDenialReason.adUnavailable);
      expect(denied, equals(const HintDenied(HintDenialReason.adUnavailable)));
      expect(
        denied,
        isNot(equals(const HintDenied(HintDenialReason.quotaExhausted))),
      );
      expect(
        denied.hashCode,
        const HintDenied(HintDenialReason.adUnavailable).hashCode,
      );
      expect(denied, isNot(equals(granted)));
    });
  });
}
