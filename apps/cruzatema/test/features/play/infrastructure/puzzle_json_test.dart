import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/play/infrastructure/json_reader.dart';
import 'package:cruzatema/features/play/infrastructure/puzzle_index_json.dart';
import 'package:cruzatema/features/play/infrastructure/puzzle_json.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _americanas() => {
  'schemaVersion': 1,
  'id': 'teste-001',
  'theme': 'teste',
  'format': 'americanas',
  'difficulty': 1,
  'width': 3,
  'height': 3,
  'cells': [
    for (var i = 0; i < 9; i++)
      if (i == 4) {'t': 'B'} else {'t': 'L'},
  ],
  'entries': [
    _entry('a1', 'across', 0, 0, 'MAR'),
    _entry('a3', 'across', 2, 0, 'UVA'),
    _entry('d1', 'down', 0, 0, 'MEU'),
    _entry('d2', 'down', 0, 2, 'RUA'),
  ],
};

Map<String, Object?> _entry(String id, String d, int r, int c, String a) => {
  'id': id,
  'direction': d,
  'row': r,
  'col': c,
  'answer': a,
  'clue': 'Dica $a',
};

Matcher _formatAt(String path, [String? message]) => throwsA(
  isA<ContentFormatException>()
      .having((e) => e.path, 'path', path)
      .having((e) => e.message, 'message', contains(message ?? '')),
);

void main() {
  group('decodePuzzle', () {
    test('maps every field to the domain', () {
      final puzzle = decodePuzzle(_americanas());
      expect(puzzle.id, 'teste-001');
      expect(puzzle.themeId, 'teste');
      expect(puzzle.format, PuzzleFormat.americanas);
      expect(puzzle.difficulty, 1);
      expect(puzzle.grid.width, 3);
      expect(puzzle.grid.cellAt(const Position(1, 1)), const BlockCell());
      final d2 = puzzle.entryById('d2');
      expect(d2.direction, Direction.down);
      expect(d2.start, const Position(0, 2));
      expect(d2.answer.value, 'RUA');
      expect(d2.clue, 'Dica RUA');
    });

    test('reads clue cells', () {
      final json = {
        ..._americanas(),
        'format': 'diretas',
        'width': 3,
        'height': 2,
        'cells': [
          {
            't': 'C',
            'clues': [
              {'entry': 'a1', 'arrow': 'downThenRight'},
              {'entry': 'd1', 'arrow': 'rightThenDown'},
            ],
          },
          {'t': 'L'},
          {'t': 'B'},
          {'t': 'L'},
          {'t': 'L'},
          {'t': 'L'},
        ],
        'entries': [
          _entry('a1', 'across', 1, 0, 'SOL'),
          _entry('d1', 'down', 0, 1, 'NO'),
        ],
      };
      final cell = decodePuzzle(json).grid.cellAt(const Position(0, 0));
      expect(
        cell,
        ClueCell(const [
          ClueRef('a1', ClueArrow.downThenRight),
          ClueRef('d1', ClueArrow.rightThenDown),
        ]),
      );
    });

    test('rejects non-objects and wrong types with the field path', () {
      expect(() => decodePuzzle([]), _formatAt(r'$', 'object'));
      expect(
        () => decodePuzzle({..._americanas(), 'width': '3'}),
        _formatAt(r'$.width', 'integer'),
      );
      expect(
        () => decodePuzzle({..._americanas(), 'width': 22}),
        _formatAt(r'$.width', 'out of range'),
      );
      expect(
        () => decodePuzzle({..._americanas(), 'cells': 'x'}),
        _formatAt(r'$.cells', 'array'),
      );
      expect(
        () => decodePuzzle({..._americanas(), 'entries': <Object?>[]}),
        _formatAt(r'$.entries', 'items'),
      );
      expect(
        () => decodePuzzle({..._americanas(), 'id': 3}),
        _formatAt(r'$.id', 'string'),
      );
    });

    test('rejects bad cells', () {
      Map<String, Object?> withCell0(Object? cell) => {
        ..._americanas(),
        'cells': [cell, ...(_americanas()['cells']! as List).skip(1)],
      };
      expect(
        () => decodePuzzle(withCell0('L')),
        _formatAt(r'$.cells[0]', 'object'),
      );
      expect(
        () => decodePuzzle(withCell0({'t': 'L', 'x': 1})),
        _formatAt(r'$.cells[0].x', 'unknown property'),
      );
      expect(
        () => decodePuzzle(withCell0({'t': 'B', 'x': 1})),
        _formatAt(r'$.cells[0].x', 'unknown property'),
      );
      expect(
        () => decodePuzzle(withCell0({'t': 'C', 'clues': <Object?>[]})),
        _formatAt(r'$.cells[0].clues', 'items'),
      );
      expect(
        () => decodePuzzle(
          withCell0({
            't': 'C',
            'clues': [
              {'entry': '', 'arrow': 'right'},
            ],
          }),
        ),
        _formatAt(r'$.cells[0].clues[0].entry', 'empty'),
      );
    });

    test('rejects bad entries', () {
      Map<String, Object?> withEntry0(Map<String, Object?> changes) => {
        ..._americanas(),
        'entries': [
          {..._entry('a1', 'across', 0, 0, 'MAR'), ...changes},
          ...(_americanas()['entries']! as List).skip(1),
        ],
      };
      expect(
        () => decodePuzzle(withEntry0({'id': ''})),
        _formatAt(r'$.entries[0].id', 'empty'),
      );
      expect(
        () => decodePuzzle(withEntry0({'direction': 'up'})),
        _formatAt(r'$.entries[0].direction', 'not one of'),
      );
      expect(
        () => decodePuzzle(withEntry0({'row': -1})),
        _formatAt(r'$.entries[0].row', 'out of range'),
      );
      expect(
        () => decodePuzzle(withEntry0({'answer': 'MÁR'})),
        _formatAt(r'$.entries[0].answer', 'not normalized'),
      );
    });
  });

  group('decodePuzzleIndex', () {
    test('rejects bad items', () {
      expect(
        () => decodePuzzleIndex({
          'schemaVersion': 1,
          'themes': <Object?>[],
          'dailyPool': [1],
        }),
        _formatAt(r'$.dailyPool[0]', 'string'),
      );
      expect(
        () => decodePuzzleIndex({'schemaVersion': 1, 'themes': <Object?>[]}),
        _formatAt(r'$.dailyPool', 'missing'),
      );
    });

    test('collections are unmodifiable', () {
      final index = decodePuzzleIndex({
        'schemaVersion': 1,
        'themes': [
          {
            'id': 't',
            'name': 'T',
            'description': '',
            'puzzles': [
              {
                'id': 't-1',
                'format': 'diretas',
                'difficulty': 2,
                'path': 't/t-1.json',
              },
            ],
          },
        ],
        'dailyPool': ['t-1'],
      });
      expect(index.themes.clear, throwsUnsupportedError);
      expect(() => index.puzzlesByTheme['t']!.clear(), throwsUnsupportedError);
      expect(index.paths.clear, throwsUnsupportedError);
      expect(index.dailyPool.clear, throwsUnsupportedError);
    });
  });

  test('exceptions describe themselves', () {
    expect(
      const ContentFormatException(r'$.x', 'bad').toString(),
      r'ContentFormatException($.x: bad)',
    );
    expect(UnsupportedSchemaVersionException(9).version, 9);
  });
}
