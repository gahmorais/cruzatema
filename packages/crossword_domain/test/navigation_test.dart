import 'package:crossword_domain/crossword_domain.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

void main() {
  final puzzle = americanas();
  final empty = PuzzleProgress(puzzleId: puzzle.id);
  final a1 = puzzle.entryById('a1');
  final a3 = puzzle.entryById('a3');
  final d1 = puzzle.entryById('d1');
  final d2 = puzzle.entryById('d2');

  group('directionAfterTap', () {
    test('tapping the selected square toggles when possible', () {
      expect(
        directionAfterTap(
          puzzle,
          const Position(0, 0),
          current: const Position(0, 0),
          direction: Direction.across,
        ),
        Direction.down,
      );
      expect(
        directionAfterTap(
          puzzle,
          const Position(0, 1),
          current: const Position(0, 1),
          direction: Direction.across,
        ),
        Direction.across,
      );
    });

    test('keeps the direction when an entry runs that way', () {
      expect(
        directionAfterTap(
          puzzle,
          const Position(0, 0),
          current: const Position(2, 2),
          direction: Direction.down,
        ),
        Direction.down,
      );
    });

    test('switches when only the other direction has an entry', () {
      expect(
        directionAfterTap(
          puzzle,
          const Position(1, 0),
          current: null,
          direction: Direction.across,
        ),
        Direction.down,
      );
      expect(
        directionAfterTap(
          puzzle,
          const Position(1, 1),
          current: null,
          direction: Direction.across,
        ),
        Direction.across,
      );
    });
  });

  group('next and previous square', () {
    test('within an entry', () {
      expect(nextPosition(a1, const Position(0, 0)), const Position(0, 1));
      expect(nextPosition(a1, const Position(0, 2)), isNull);
      expect(nextPosition(a1, const Position(2, 2)), isNull);
      expect(previousPosition(a1, const Position(0, 1)), const Position(0, 0));
      expect(previousPosition(a1, const Position(0, 0)), isNull);
      expect(previousPosition(a1, const Position(2, 2)), isNull);
    });

    test('next empty square skips filled ones', () {
      final p = empty.copyWith(filled: {const Position(1, 2): 'U'});
      expect(
        nextEmptyPosition(d2, const Position(0, 2), p),
        const Position(2, 2),
      );
      final full = p.copyWith(filled: {...p.filled, const Position(2, 2): 'A'});
      expect(nextEmptyPosition(d2, const Position(0, 2), full), isNull);
      expect(nextEmptyPosition(d2, const Position(0, 0), p), isNull);
    });

    test('first empty square, or the start when full', () {
      final p = empty.copyWith(filled: {const Position(0, 0): 'M'});
      expect(firstEmptyPosition(a1, p), const Position(0, 1));
      expect(firstEmptyPosition(a3, p), const Position(2, 0));
      final full = filledExcept(puzzle, {});
      expect(firstEmptyPosition(a1, full), a1.start);
    });
  });

  group('nextEntry', () {
    test('cycles forward and backward', () {
      expect(nextEntry(puzzle, a1, empty), a3);
      expect(nextEntry(puzzle, d2, empty), a1);
      expect(nextEntry(puzzle, a1, empty, backwards: true), d2);
      expect(nextEntry(puzzle, d1, empty, backwards: true), a3);
    });

    test('skips entries that are already full', () {
      final p = empty.copyWith(
        filled: {for (final pos in a3.positions) pos: 'X'},
      );
      expect(nextEntry(puzzle, a1, p), d1);
    });

    test('returns the adjacent entry when all others are full', () {
      expect(nextEntry(puzzle, a1, filledExcept(puzzle, {})), a3);
    });
  });
}
