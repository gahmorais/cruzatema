import 'package:crossword_domain/crossword_domain.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

List<String> problemsOf({
  PuzzleFormat format = PuzzleFormat.americanas,
  int difficulty = 1,
  Grid? grid,
  List<Entry>? entries,
}) => Puzzle.validate(
  format: format,
  difficulty: difficulty,
  grid: grid ?? americanasGrid(),
  entries: entries ?? americanasEntries(),
);

void main() {
  group('Puzzle (americanas)', () {
    final puzzle = americanas();

    test('exposes its data', () {
      expect(puzzle.id, 'tst-001');
      expect(puzzle.themeId, 'tst');
      expect(puzzle.format, PuzzleFormat.americanas);
      expect(puzzle.difficulty, 1);
      expect(puzzle.letterCount, 8);
      expect(puzzle.letterPositions.length, 8);
      expect(puzzle.letterPositions.first, const Position(0, 0));
    });

    test('orders entries across first, then down, by start', () {
      expect(puzzle.entries.map((e) => e.id), ['a1', 'a3', 'd1', 'd2']);
      expect(
        () => puzzle.entries.add(puzzle.entries.first),
        throwsUnsupportedError,
      );
    });

    test('solution comes from the entries', () {
      expect(puzzle.solutionAt(const Position(0, 0)), 'M');
      expect(puzzle.solutionAt(const Position(1, 2)), 'U');
      expect(puzzle.solutionAt(const Position(2, 1)), 'V');
      expect(
        () => puzzle.solutionAt(const Position(1, 1)),
        throwsArgumentError,
      );
      expect(puzzle.isLetter(const Position(1, 1)), isFalse);
      expect(puzzle.isLetter(const Position(0, 1)), isTrue);
    });

    test('finds entries by square and direction', () {
      expect(puzzle.entriesAt(const Position(0, 0)).map((e) => e.id), [
        'a1',
        'd1',
      ]);
      expect(puzzle.entriesAt(const Position(1, 1)), isEmpty);
      expect(puzzle.entryAt(const Position(0, 2), Direction.down)?.id, 'd2');
      expect(puzzle.entryAt(const Position(0, 1), Direction.down), isNull);
      expect(puzzle.entryById('a3').answer.value, 'UVA');
      expect(() => puzzle.entryById('zz'), throwsArgumentError);
    });

    test('numbers start squares row by row', () {
      expect(puzzle.numberAt(const Position(0, 0)), 1);
      expect(puzzle.numberAt(const Position(0, 2)), 2);
      expect(puzzle.numberAt(const Position(2, 0)), 3);
      expect(puzzle.numberAt(const Position(0, 1)), isNull);
    });

    test('equality by id', () {
      expect(puzzle, equals(americanas()));
      expect(puzzle.hashCode, americanas().hashCode);
      expect(puzzle, isNot(equals(americanas(id: 'other'))));
      expect(puzzle.toString(), 'Puzzle(tst-001)');
    });
  });

  group('Puzzle (diretas)', () {
    test('accepts straight and bent arrows', () {
      final straight = diretas();
      expect(straight.solutionAt(const Position(1, 0)), 'P');
      expect(straight.solutionAt(const Position(2, 0)), 'E');
      final bent = diretasBentArrows();
      expect(bent.solutionAt(const Position(1, 1)), 'O');
      expect(bent.entryAt(const Position(1, 1), Direction.down)?.id, 'd1');
    });
  });

  group('Puzzle.validate', () {
    test('accepts a valid puzzle', () {
      expect(problemsOf(), isEmpty);
    });

    test('factory throws with every problem found', () {
      expect(
        () => Puzzle(
          id: 'bad',
          themeId: 't',
          format: PuzzleFormat.americanas,
          difficulty: 9,
          grid: americanasGrid(),
          entries: const [],
        ),
        throwsA(
          isA<InvalidPuzzleException>()
              .having((e) => e.puzzleId, 'puzzleId', 'bad')
              .having((e) => e.problems.length, 'problems', greaterThan(1))
              .having((e) => e.toString(), 'toString', contains('bad')),
        ),
      );
    });

    final cases = <String, (List<String>, String)>{
      'difficulty out of range': (problemsOf(difficulty: 0), 'difficulty'),
      'no entries': (problemsOf(entries: []), 'no entries'),
      'duplicate id': (
        problemsOf(
          entries: [
            ...americanasEntries().take(3),
            entry('a1', Direction.down, 0, 2, 'RUA'),
          ],
        ),
        'duplicate entry id',
      ),
      'duplicate answer': (
        problemsOf(
          grid: Grid(
            width: 3,
            height: 3,
            cells: const [l, l, l, b, b, b, l, l, l],
          ),
          entries: [
            entry('a1', Direction.across, 0, 0, 'MAR'),
            entry('a2', Direction.across, 2, 0, 'MAR'),
          ],
        ),
        'duplicate answer',
      ),
      'empty clue': (
        problemsOf(
          entries: [
            entry('a1', Direction.across, 0, 0, 'MAR', '  '),
            ...americanasEntries().skip(1),
          ],
        ),
        'no clue',
      ),
      'answer too short': (
        problemsOf(
          grid: Grid(width: 2, height: 1, cells: const [l, b]),
          entries: [entry('a1', Direction.across, 0, 0, 'A')],
        ),
        'too short',
      ),
      'outside the grid': (
        problemsOf(
          entries: [
            entry('a1', Direction.across, 0, 1, 'MAR'),
            ...americanasEntries().skip(1),
          ],
        ),
        'outside the grid',
      ),
      'over a block': (
        problemsOf(
          entries: [
            ...americanasEntries(),
            entry('a2', Direction.across, 1, 0, 'EU'),
          ],
        ),
        'not a letter cell',
      ),
      'crossing mismatch': (
        problemsOf(
          entries: [
            entry('a1', Direction.across, 0, 0, 'SAR'),
            ...americanasEntries().skip(1),
          ],
        ),
        'crosses',
      ),
      'same direction overlap': (
        problemsOf(
          grid: Grid(width: 4, height: 1, cells: const [l, l, l, l]),
          entries: [
            entry('a1', Direction.across, 0, 0, 'MAR'),
            entry('a2', Direction.across, 0, 1, 'ARE'),
          ],
        ),
        'already used across',
      ),
      'uncovered letter cell': (
        problemsOf(entries: americanasEntries().take(3).toList()),
        'belongs to no entry',
      ),
      'clue cell in americanas': (
        problemsOf(
          grid: Grid(
            width: 3,
            height: 1,
            cells: [
              ClueCell(const [ClueRef('a1', ClueArrow.right)]),
              l,
              l,
            ],
          ),
          entries: [entry('a1', Direction.across, 0, 1, 'OI')],
        ),
        'in an americanas puzzle',
      ),
      'clue to unknown entry': (
        problemsOf(
          format: PuzzleFormat.diretas,
          grid: Grid(
            width: 3,
            height: 1,
            cells: [
              ClueCell(const [ClueRef('zz', ClueArrow.right)]),
              l,
              l,
            ],
          ),
          entries: [entry('a1', Direction.across, 0, 1, 'OI')],
        ),
        'points to zz',
      ),
      'arrow mismatch': (
        problemsOf(
          format: PuzzleFormat.diretas,
          grid: Grid(
            width: 3,
            height: 1,
            cells: [
              ClueCell(const [ClueRef('a1', ClueArrow.down)]),
              l,
              l,
            ],
          ),
          entries: [entry('a1', Direction.across, 0, 1, 'OI')],
        ),
        'does not match',
      ),
      'run without entry': (
        problemsOf(
          grid: Grid(width: 2, height: 2, cells: const [l, l, l, l]),
          entries: [
            entry('a1', Direction.across, 0, 0, 'OI'),
            entry('a2', Direction.across, 1, 0, 'SE'),
          ],
        ),
        'run of 2 letters at Position(0, 0) down is not an entry',
      ),
      'entry not a whole run': (
        problemsOf(
          grid: Grid(width: 3, height: 2, cells: const [l, l, l, b, b, l]),
          entries: [
            entry('a1', Direction.across, 0, 0, 'MA'),
            entry('d1', Direction.down, 0, 2, 'RU'),
          ],
        ),
        'entry a1 is not a whole run',
      ),
      'diretas entry without clue': (
        problemsOf(
          format: PuzzleFormat.diretas,
          grid: Grid(width: 2, height: 1, cells: const [l, l]),
          entries: [entry('a1', Direction.across, 0, 0, 'OI')],
        ),
        'has 0 clue cells',
      ),
      'diretas entry with two clues': (
        problemsOf(
          format: PuzzleFormat.diretas,
          grid: Grid(
            width: 3,
            height: 2,
            cells: [
              ClueCell(const [ClueRef('a1', ClueArrow.right)]),
              l,
              l,
              ClueCell(const [ClueRef('a1', ClueArrow.right)]),
              b,
              b,
            ],
          ),
          entries: [entry('a1', Direction.across, 0, 1, 'OI')],
        ),
        'has 2 clue cells',
      ),
    };
    for (final MapEntry(key: name, value: (problems, expected))
        in cases.entries) {
      test('rejects: $name', () {
        expect(problems, contains(contains(expected)));
      });
    }
  });
}
