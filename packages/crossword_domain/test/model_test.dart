import 'package:crossword_domain/crossword_domain.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

void main() {
  group('Cell', () {
    test('letter and block cells have value equality', () {
      // Non-const instances on purpose, to exercise ==.
      // ignore: prefer_const_constructors
      expect(LetterCell(), equals(const LetterCell()));
      // Non-const instance on purpose, to exercise ==.
      // ignore: prefer_const_constructors
      expect(BlockCell(), equals(const BlockCell()));
      expect(const LetterCell(), isNot(equals(const BlockCell())));
      expect(const LetterCell().hashCode, const LetterCell().hashCode);
      expect(const BlockCell().hashCode, const BlockCell().hashCode);
      expect(const LetterCell().toString(), 'LetterCell');
      expect(const BlockCell().toString(), 'BlockCell');
    });

    test('clue cell holds one or two clues', () {
      const ref = ClueRef('a1', ClueArrow.right);
      expect(ClueCell(const [ref]).clues, const [ref]);
      expect(() => ClueCell(const []), throwsArgumentError);
      expect(() => ClueCell(const [ref, ref, ref]), throwsArgumentError);
      expect(
        () => ClueCell(const [ref]).clues.add(ref),
        throwsUnsupportedError,
      );
    });

    test('clue cell equality', () {
      const a = ClueRef('a1', ClueArrow.right);
      const d = ClueRef('d1', ClueArrow.down);
      expect(ClueCell(const [a, d]), equals(ClueCell(const [a, d])));
      expect(ClueCell(const [a, d]), isNot(equals(ClueCell(const [d, a]))));
      expect(ClueCell(const [a]), isNot(equals(ClueCell(const [a, d]))));
      expect(ClueCell(const [a, d]).hashCode, ClueCell(const [a, d]).hashCode);
      expect(ClueCell(const [a]).toString(), contains('a1'));
    });

    test('clue ref equality and toString', () {
      expect(
        const ClueRef('a1', ClueArrow.right),
        equals(const ClueRef('a1', ClueArrow.right)),
      );
      expect(
        const ClueRef('a1', ClueArrow.right),
        isNot(equals(const ClueRef('a1', ClueArrow.down))),
      );
      expect(
        const ClueRef('a1', ClueArrow.right).hashCode,
        const ClueRef('a1', ClueArrow.right).hashCode,
      );
      expect(
        const ClueRef('a1', ClueArrow.down).toString(),
        'ClueRef(a1, down)',
      );
    });

    test('arrows give start and direction', () {
      const at = Position(3, 4);
      expect(ClueArrow.right.startFrom(at), const Position(3, 5));
      expect(ClueArrow.right.direction, Direction.across);
      expect(ClueArrow.down.startFrom(at), const Position(4, 4));
      expect(ClueArrow.down.direction, Direction.down);
      expect(ClueArrow.downThenRight.startFrom(at), const Position(4, 4));
      expect(ClueArrow.downThenRight.direction, Direction.across);
      expect(ClueArrow.rightThenDown.startFrom(at), const Position(3, 5));
      expect(ClueArrow.rightThenDown.direction, Direction.down);
    });
  });

  group('Entry', () {
    test('derives its positions', () {
      final e = entry('d1', Direction.down, 1, 2, 'MAR');
      expect(e.positions, const [
        Position(1, 2),
        Position(2, 2),
        Position(3, 2),
      ]);
      expect(e.length, 3);
      expect(e.indexOf(const Position(2, 2)), 1);
      expect(e.indexOf(const Position(2, 3)), -1);
      expect(e.covers(const Position(3, 2)), isTrue);
      expect(e.covers(const Position(0, 2)), isFalse);
    });

    test('equality, hash and toString', () {
      final a = entry('a1', Direction.across, 0, 0, 'MAR', 'x');
      expect(a, equals(entry('a1', Direction.across, 0, 0, 'MAR', 'x')));
      expect(a, isNot(equals(entry('a1', Direction.across, 0, 0, 'MAR', 'y'))));
      expect(
        a.hashCode,
        entry('a1', Direction.across, 0, 0, 'MAR', 'x').hashCode,
      );
      expect(a.toString(), contains('MAR'));
    });
  });

  group('Grid', () {
    test('rejects bad sizes', () {
      expect(
        () => Grid(width: 0, height: 1, cells: const []),
        throwsArgumentError,
      );
      expect(
        () => Grid(width: 2, height: 2, cells: const [l, l, l]),
        throwsArgumentError,
      );
    });

    test('reads cells by position', () {
      final grid = americanasGrid();
      expect(grid.cellAt(const Position(1, 1)), const BlockCell());
      expect(grid.cellAt(const Position(2, 2)), const LetterCell());
      expect(() => grid.cellAt(const Position(3, 0)), throwsRangeError);
      expect(() => grid.cellAt(const Position(0, -1)), throwsRangeError);
      expect(grid.contains(const Position(2, 2)), isTrue);
      expect(grid.contains(const Position(0, 3)), isFalse);
      expect(grid.positions.length, 9);
      expect(grid.positions.first, const Position(0, 0));
      expect(grid.positions.last, const Position(2, 2));
    });

    test('equality', () {
      expect(americanasGrid(), equals(americanasGrid()));
      expect(americanasGrid().hashCode, americanasGrid().hashCode);
      expect(
        americanasGrid(),
        isNot(equals(Grid(width: 3, height: 3, cells: List.filled(9, l)))),
      );
      expect(
        Grid(width: 1, height: 2, cells: const [l, l]),
        isNot(equals(Grid(width: 2, height: 1, cells: const [l, l]))),
      );
    });
  });

  group('PuzzleTheme and PuzzleSummary', () {
    test('value equality', () {
      const t = PuzzleTheme(id: 'a', name: 'A', description: 'd');
      expect(
        t,
        equals(const PuzzleTheme(id: 'a', name: 'A', description: 'd')),
      );
      expect(
        t,
        isNot(equals(const PuzzleTheme(id: 'a', name: 'B', description: 'd'))),
      );
      expect(
        t.hashCode,
        const PuzzleTheme(id: 'a', name: 'A', description: 'd').hashCode,
      );
      expect(t.toString(), 'PuzzleTheme(a)');

      const s = PuzzleSummary(
        id: 'x',
        themeId: 'a',
        format: PuzzleFormat.diretas,
        difficulty: 2,
      );
      const same = PuzzleSummary(
        id: 'x',
        themeId: 'a',
        format: PuzzleFormat.diretas,
        difficulty: 2,
      );
      expect(s, equals(same));
      expect(s.hashCode, same.hashCode);
      expect(
        s,
        isNot(
          equals(
            const PuzzleSummary(
              id: 'x',
              themeId: 'a',
              format: PuzzleFormat.diretas,
              difficulty: 3,
            ),
          ),
        ),
      );
      expect(s.toString(), 'PuzzleSummary(x)');
    });
  });

  group('PuzzleProgress', () {
    test('starts empty', () {
      final p = PuzzleProgress(puzzleId: 'x');
      expect(p.filled, isEmpty);
      expect(p.revealed, isEmpty);
      expect(p.wrong, isEmpty);
      expect(p.hintsUsed, 0);
      expect(p.elapsed, Duration.zero);
      expect(p.isCompleted, isFalse);
      expect(p.letterAt(const Position(0, 0)), isNull);
    });

    test('collections are copied and unmodifiable', () {
      final source = {const Position(0, 0): 'A'};
      final p = PuzzleProgress(puzzleId: 'x', filled: source);
      source[const Position(0, 1)] = 'B';
      expect(p.filled.length, 1);
      expect(
        () => p.filled[const Position(1, 1)] = 'C',
        throwsUnsupportedError,
      );
      expect(
        () => p.revealed.add(const Position(0, 0)),
        throwsUnsupportedError,
      );
      expect(() => p.wrong.add(const Position(0, 0)), throwsUnsupportedError);
    });

    test('copyWith replaces only the given fields', () {
      final when = DateTime(2026, 12, 19);
      final p = PuzzleProgress(puzzleId: 'x', hintsUsed: 1);
      final c = p.copyWith(
        filled: {const Position(0, 0): 'A'},
        revealed: {const Position(0, 0)},
        wrong: {const Position(1, 1)},
        hintsUsed: 2,
        elapsed: const Duration(seconds: 5),
        completedAt: when,
      );
      expect(c.puzzleId, 'x');
      expect(c.letterAt(const Position(0, 0)), 'A');
      expect(c.revealed, {const Position(0, 0)});
      expect(c.wrong, {const Position(1, 1)});
      expect(c.hintsUsed, 2);
      expect(c.elapsed, const Duration(seconds: 5));
      expect(c.completedAt, when);
      expect(c.isCompleted, isTrue);
      expect(p.copyWith(), equals(p));
    });

    test('value equality ignores insertion order', () {
      final a = PuzzleProgress(
        puzzleId: 'x',
        filled: {const Position(0, 0): 'A', const Position(0, 1): 'B'},
        revealed: {const Position(0, 0), const Position(0, 1)},
      );
      final b = PuzzleProgress(
        puzzleId: 'x',
        filled: {const Position(0, 1): 'B', const Position(0, 0): 'A'},
        revealed: {const Position(0, 1), const Position(0, 0)},
      );
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(equals(b.copyWith(hintsUsed: 1))));
      expect(a, isNot(equals(b.copyWith(filled: {const Position(0, 0): 'A'}))));
      expect(a.toString(), contains('filled: 2'));
    });
  });
}
