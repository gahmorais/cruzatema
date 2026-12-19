import 'dart:convert';
import 'dart:io';

import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/play/infrastructure/json_reader.dart';
import 'package:cruzatema/features/play/infrastructure/puzzle_index_json.dart';
import 'package:cruzatema/features/play/infrastructure/puzzle_json.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fixtures shared with `tools/crossword-gen`: both sides must accept the
/// valid ones and reject the invalid ones, each for its own reason.
const _fixtures = '../../schema/fixtures';

Object? _read(String path) => jsonDecode(File(path).readAsStringSync());

Iterable<File> _jsonFiles(String dir) =>
    Directory(dir)
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

String _name(File file) => file.uri.pathSegments.last.replaceAll('.json', '');

Matcher _format(String path) => throwsA(
  isA<ContentFormatException>().having((e) => e.path, 'path', contains(path)),
);

Matcher _semantic(String problem) => throwsA(
  isA<InvalidPuzzleException>().having(
    (e) => e.problems,
    'problems',
    contains(contains(problem)),
  ),
);

/// Why each invalid puzzle fixture must be rejected.
final _invalidPuzzles = <String, Matcher>{
  'unsupported-schema-version': throwsA(
    isA<UnsupportedSchemaVersionException>(),
  ),
  'missing-entries': _format(r'$.entries'),
  'extra-property': _format(r'$.author'),
  'bad-id': _format(r'$.id'),
  'unknown-format': _format(r'$.format'),
  'difficulty-out-of-range': _format(r'$.difficulty'),
  'unknown-cell-type': _format(r'$.cells[4].t'),
  'unknown-arrow': _format(r'$.cells[0].clues[0].arrow'),
  'answer-not-normalized': _format(r'$.entries[0].answer'),
  'blank-clue': _semantic('no clue'),
  'cells-count-mismatch': _format(r'$.cells'),
  'entry-outside-grid': _semantic('outside the grid'),
  'entry-over-block': _semantic('not a letter cell'),
  'crossing-mismatch': _semantic('crosses'),
  'uncovered-letter-cell': _semantic('belongs to no entry'),
  'duplicate-entry-id': _semantic('duplicate entry id'),
  'duplicate-answer': _semantic('duplicate answer'),
  'clue-cell-in-americanas': _semantic('in an americanas puzzle'),
  'clue-to-unknown-entry': _semantic('points to zz'),
  'arrow-mismatch': _semantic('does not match'),
  'diretas-entry-without-clue': _semantic('has 0 clue cells'),
  'run-without-entry': _semantic('is not an entry'),
  'entry-not-whole-run': _semantic('is not a whole run'),
};

final _invalidIndexes = <String, Matcher>{
  'unsupported-schema-version': throwsA(
    isA<UnsupportedSchemaVersionException>(),
  ),
  'daily-unknown-puzzle': _format(r'$.dailyPool[2]'),
  'duplicate-puzzle-id': _format(r'$.themes[1].puzzles[0].id'),
  'duplicate-theme-id': _format(r'$.themes[1].id'),
  'bad-path': _format(r'$.themes[0].puzzles[0].path'),
  'extra-property': _format(r'$.generatedAt'),
};

void main() {
  group('valid puzzle fixtures', () {
    final files = _jsonFiles('$_fixtures/valid');
    test('exist', () => expect(files, isNotEmpty));
    for (final file in files) {
      test(_name(file), () {
        final puzzle = decodePuzzle(_read(file.path));
        expect(puzzle.id, startsWith('teste-'));
      });
    }
  });

  group('invalid puzzle fixtures', () {
    final files = _jsonFiles('$_fixtures/invalid');
    test('every fixture has an expected reason', () {
      expect(files.map(_name).toSet(), _invalidPuzzles.keys.toSet());
    });
    for (final file in files) {
      test(_name(file), () {
        expect(
          () => decodePuzzle(_read(file.path)),
          _invalidPuzzles[_name(file)],
        );
      });
    }
  });

  group('index fixtures', () {
    test('valid index', () {
      final index = decodePuzzleIndex(
        _read('$_fixtures/index/valid/index.json'),
      );
      expect(index.themes.map((t) => t.id), ['teste', 'vazio']);
      expect(index.puzzlesByTheme['teste']!.map((p) => p.id), [
        'teste-americanas-001',
        'teste-diretas-001',
        'teste-diretas-002',
      ]);
      expect(index.puzzlesByTheme['vazio'], isEmpty);
      expect(index.paths['teste-diretas-002'], 'teste/teste-diretas-002.json');
      expect(index.dailyPool, ['teste-diretas-001', 'teste-americanas-001']);
    });

    final files = _jsonFiles('$_fixtures/index/invalid');
    test('every invalid index has an expected reason', () {
      expect(files.map(_name).toSet(), _invalidIndexes.keys.toSet());
    });
    for (final file in files) {
      test('invalid index: ${_name(file)}', () {
        expect(
          () => decodePuzzleIndex(_read(file.path)),
          _invalidIndexes[_name(file)],
        );
      });
    }
  });
}
