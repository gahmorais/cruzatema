import 'package:crossword_domain/crossword_domain.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';
import 'support/fixtures.dart';

void main() {
  final now = DateTime(2026, 12, 19, 10, 30);
  late FakeClock clock;
  late Puzzle puzzle;
  late PuzzleProgress empty;

  setUp(() {
    clock = FakeClock(now);
    puzzle = americanas();
    empty = PuzzleProgress(puzzleId: puzzle.id);
  });

  group('FillCell', () {
    test('writes the normalized letter and clears a wrong mark', () {
      final start = empty.copyWith(wrong: {const Position(0, 0)});
      final update = FillCell(clock)(puzzle, start, const Position(0, 0), 'm');
      expect(update.progress.letterAt(const Position(0, 0)), 'M');
      expect(update.progress.wrong, isEmpty);
      expect(update.events, isEmpty);
      final cedilha = FillCell(clock)(puzzle, empty, const Position(0, 0), 'ç');
      expect(cedilha.progress.letterAt(const Position(0, 0)), 'C');
    });

    test('completes the puzzle on the last right letter', () {
      final almost = filledExcept(puzzle, {
        const Position(2, 2),
      }).copyWith(hintsUsed: 1, elapsed: const Duration(minutes: 3));
      final update = FillCell(clock)(puzzle, almost, const Position(2, 2), 'A');
      expect(update.progress.completedAt, now);
      expect(update.events, [
        PuzzleCompleted(
          puzzle.id,
          elapsed: const Duration(minutes: 3),
          hintsUsed: 1,
        ),
      ]);
    });

    test('does not complete with a wrong last letter, and marks it', () {
      final almost = filledExcept(puzzle, {const Position(2, 2)});
      final update = FillCell(clock)(puzzle, almost, const Position(2, 2), 'X');
      expect(update.progress.isCompleted, isFalse);
      expect(update.progress.wrong, {const Position(2, 2)});
      expect(update.events, isEmpty);
    });

    test('filling the last square marks every wrong letter of the grid', () {
      final almost = filledExcept(puzzle, {const Position(2, 2)}).copyWith(
        filled: {
          ...filledExcept(puzzle, {const Position(2, 2)}).filled,
          const Position(0, 0): 'X',
          const Position(2, 0): 'Y',
        },
      );
      final update = FillCell(clock)(puzzle, almost, const Position(2, 2), 'A');
      expect(update.progress.isCompleted, isFalse);
      expect(update.progress.wrong, {
        const Position(0, 0),
        const Position(2, 0),
      });
      expect(update.events, isEmpty);
    });

    test('does not mark wrong letters while squares are empty', () {
      final start = filledExcept(puzzle, {
        const Position(2, 1),
        const Position(2, 2),
      });
      final update = FillCell(clock)(puzzle, start, const Position(2, 2), 'X');
      expect(update.progress.wrong, isEmpty);
    });

    test('ignores revealed squares and completed puzzles', () {
      final revealed = empty.copyWith(
        filled: {const Position(0, 0): 'M'},
        revealed: {const Position(0, 0)},
      );
      expect(
        FillCell(clock)(puzzle, revealed, const Position(0, 0), 'X').progress,
        revealed,
      );
      final done = filledExcept(puzzle, {}).copyWith(completedAt: now);
      expect(
        FillCell(clock)(puzzle, done, const Position(0, 0), 'X').progress,
        done,
      );
    });

    test('rejects bad input', () {
      final fill = FillCell(clock);
      expect(
        () => fill(puzzle, empty, const Position(1, 1), 'A'),
        throwsArgumentError,
      );
      expect(
        () => fill(puzzle, empty, const Position(0, 0), 'AB'),
        throwsArgumentError,
      );
      expect(
        () => fill(puzzle, empty, const Position(0, 0), '1'),
        throwsArgumentError,
      );
      expect(
        () => fill(
          puzzle,
          PuzzleProgress(puzzleId: 'other'),
          const Position(0, 0),
          'A',
        ),
        throwsArgumentError,
      );
    });
  });

  group('ClearCell', () {
    const clear = ClearCell();

    test('erases a letter and its wrong mark', () {
      final start = empty.copyWith(
        filled: {const Position(0, 0): 'X'},
        wrong: {const Position(0, 0)},
      );
      final update = clear(puzzle, start, const Position(0, 0));
      expect(update.progress.filled, isEmpty);
      expect(update.progress.wrong, isEmpty);
      expect(update.events, isEmpty);
    });

    test('ignores empty, revealed and completed', () {
      expect(clear(puzzle, empty, const Position(0, 0)).progress, empty);
      final revealed = empty.copyWith(
        filled: {const Position(0, 0): 'M'},
        revealed: {const Position(0, 0)},
      );
      expect(clear(puzzle, revealed, const Position(0, 0)).progress, revealed);
      final done = filledExcept(puzzle, {}).copyWith(completedAt: now);
      expect(clear(puzzle, done, const Position(0, 0)).progress, done);
    });

    test('rejects non-letter squares', () {
      expect(
        () => clear(puzzle, empty, const Position(1, 1)),
        throwsArgumentError,
      );
    });
  });

  group('CheckEntry', () {
    const check = CheckEntry();

    test('marks wrong letters and unmarks right ones', () {
      final start = empty.copyWith(
        filled: {const Position(0, 0): 'M', const Position(0, 1): 'X'},
        wrong: {const Position(0, 0)},
      );
      final update = check(puzzle, start, 'a1');
      expect(update.progress.wrong, {const Position(0, 1)});
    });

    test('keeps wrong marks of other entries', () {
      final start = empty.copyWith(
        filled: {const Position(2, 1): 'X'},
        wrong: {const Position(2, 1)},
      );
      expect(check(puzzle, start, 'a1').progress.wrong, {const Position(2, 1)});
    });

    test('ignores completed puzzles and rejects unknown entries', () {
      final done = filledExcept(puzzle, {}).copyWith(completedAt: now);
      expect(check(puzzle, done, 'a1').progress, done);
      expect(() => check(puzzle, empty, 'zz'), throwsArgumentError);
    });
  });

  group('CheckPuzzle', () {
    const check = CheckPuzzle();

    test('marks every wrong letter and leaves empty squares alone', () {
      final start = empty.copyWith(
        filled: {
          const Position(0, 0): 'X',
          const Position(0, 1): 'A',
          const Position(2, 2): 'Y',
        },
        wrong: {const Position(0, 1)},
      );
      expect(check(puzzle, start).progress.wrong, {
        const Position(0, 0),
        const Position(2, 2),
      });
      expect(check(puzzle, start).events, isEmpty);
    });

    test('ignores completed puzzles and rejects other puzzles', () {
      final done = filledExcept(puzzle, {}).copyWith(completedAt: now);
      expect(check(puzzle, done).progress, done);
      expect(
        () => check(puzzle, PuzzleProgress(puzzleId: 'other')),
        throwsArgumentError,
      );
    });
  });

  group('RevealLetter', () {
    test('writes, locks and counts one hint', () {
      final start = empty.copyWith(
        filled: {const Position(0, 1): 'X'},
        wrong: {const Position(0, 1)},
      );
      final update = RevealLetter(clock)(puzzle, start, const Position(0, 1));
      expect(update.progress.letterAt(const Position(0, 1)), 'A');
      expect(update.progress.revealed, {const Position(0, 1)});
      expect(update.progress.wrong, isEmpty);
      expect(update.progress.hintsUsed, 1);
    });

    test('can complete the puzzle', () {
      final almost = filledExcept(puzzle, {const Position(2, 1)});
      final update = RevealLetter(clock)(puzzle, almost, const Position(2, 1));
      expect(update.progress.isCompleted, isTrue);
      expect(update.events.single, isA<PuzzleCompleted>());
      expect((update.events.single as PuzzleCompleted).hintsUsed, 1);
    });

    test('filling the last square marks the wrong letters elsewhere', () {
      final almost = filledExcept(puzzle, {const Position(2, 1)});
      final start = almost.copyWith(
        filled: {...almost.filled, const Position(0, 0): 'X'},
      );
      final update = RevealLetter(clock)(puzzle, start, const Position(2, 1));
      expect(update.progress.isCompleted, isFalse);
      expect(update.progress.wrong, {const Position(0, 0)});
    });

    test('ignores revealed squares and completed puzzles', () {
      final once = RevealLetter(clock)(puzzle, empty, const Position(0, 0));
      final twice = RevealLetter(clock)(
        puzzle,
        once.progress,
        const Position(0, 0),
      );
      expect(twice.progress.hintsUsed, 1);
      final done = filledExcept(puzzle, {}).copyWith(completedAt: now);
      expect(
        RevealLetter(clock)(puzzle, done, const Position(0, 0)).progress,
        done,
      );
      expect(
        () => RevealLetter(clock)(puzzle, empty, const Position(1, 1)),
        throwsArgumentError,
      );
    });
  });

  group('RevealEntry', () {
    test('reveals every square for one hint', () {
      final update = RevealEntry(clock)(puzzle, empty, 'd2');
      expect(update.progress.hintsUsed, 1);
      expect(update.progress.revealed, {
        const Position(0, 2),
        const Position(1, 2),
        const Position(2, 2),
      });
      expect(update.progress.letterAt(const Position(1, 2)), 'U');
    });

    test('completes when it fills the last squares', () {
      final almost = filledExcept(puzzle, {const Position(1, 2)});
      final update = RevealEntry(clock)(puzzle, almost, 'd2');
      expect(update.progress.completedAt, now);
      expect(update.events.single, isA<PuzzleCompleted>());
    });

    test('ignores fully revealed entries and completed puzzles', () {
      final once = RevealEntry(clock)(puzzle, empty, 'a1').progress;
      expect(RevealEntry(clock)(puzzle, once, 'a1').progress, once);
      final done = filledExcept(puzzle, {}).copyWith(completedAt: now);
      expect(RevealEntry(clock)(puzzle, done, 'a1').progress, done);
      expect(
        () => RevealEntry(clock)(puzzle, empty, 'zz'),
        throwsArgumentError,
      );
    });
  });

  group('ComputeProgress', () {
    const compute = ComputeProgress();

    test('empty puzzle', () {
      final s = compute(puzzle, empty);
      expect(s.totalCells, 8);
      expect(s.filledCells, 0);
      expect(s.correctCells, 0);
      expect(s.solvedEntryIds, isEmpty);
      expect(s.isSolved, isFalse);
      expect(s.filledFraction, 0);
    });

    test('counts filled, correct and solved entries', () {
      final p = empty.copyWith(
        filled: {
          const Position(0, 0): 'M',
          const Position(0, 1): 'A',
          const Position(0, 2): 'R',
          const Position(1, 0): 'X',
        },
      );
      final s = compute(puzzle, p);
      expect(s.filledCells, 4);
      expect(s.correctCells, 3);
      expect(s.solvedEntryIds, {'a1'});
      expect(s.filledFraction, 0.5);
      expect(s.toString(), contains('4/8'));
    });

    test('solved puzzle', () {
      final s = compute(puzzle, filledExcept(puzzle, {}));
      expect(s.isSolved, isTrue);
      expect(s.solvedEntryIds, {'a1', 'a3', 'd1', 'd2'});
      expect(isSolved(puzzle, filledExcept(puzzle, {})), isTrue);
      expect(isSolved(puzzle, empty), isFalse);
      expect(isFilled(puzzle, filledExcept(puzzle, {})), isTrue);
      expect(
        isFilled(puzzle, filledExcept(puzzle, {const Position(0, 0)})),
        isFalse,
      );
    });

    test('summary equality', () {
      expect(compute(puzzle, empty), equals(compute(puzzle, empty)));
      expect(compute(puzzle, empty).hashCode, compute(puzzle, empty).hashCode);
      expect(
        compute(puzzle, empty),
        isNot(equals(compute(puzzle, filledExcept(puzzle, {})))),
      );
      const zero = ProgressSummary(
        totalCells: 0,
        filledCells: 0,
        correctCells: 0,
        solvedEntryIds: {},
        isSolved: false,
      );
      expect(zero.filledFraction, 0);
    });
  });

  group('ProgressUpdate', () {
    test('value equality', () {
      final a = ProgressUpdate(empty, [PuzzleStarted(puzzle.id)]);
      expect(a, equals(ProgressUpdate(empty, [PuzzleStarted(puzzle.id)])));
      expect(
        a.hashCode,
        ProgressUpdate(empty, [PuzzleStarted(puzzle.id)]).hashCode,
      );
      expect(a, isNot(equals(ProgressUpdate(empty))));
      expect(
        a,
        isNot(equals(ProgressUpdate(empty, const [PuzzleStarted('x')]))),
      );
    });
  });
}
