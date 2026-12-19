import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/play/infrastructure/json_reader.dart';

/// Reads puzzle files produced by `tools/crossword-gen`, following
/// `schema/puzzle.v1.schema.json`.
///
/// Dispatches on `schemaVersion`, so older files keep working when the
/// contract evolves. Throws a [ContentFormatException] for files that break
/// the contract structure and an [InvalidPuzzleException] for puzzles that
/// break its semantic rules.
Puzzle decodePuzzle(Object? json) {
  final reader = JsonReader(json);
  final version = reader.raw('schemaVersion');
  return switch (version) {
    1 => _decodeV1(reader),
    _ => throw UnsupportedSchemaVersionException(version),
  };
}

const _v1Keys = {
  'schemaVersion',
  'id',
  'theme',
  'format',
  'difficulty',
  'width',
  'height',
  'cells',
  'entries',
};

const _maxSide = 21;

Puzzle _decodeV1(JsonReader reader) {
  reader.onlyKeys(_v1Keys);
  final width = reader.integer('width', min: 2, max: _maxSide);
  final height = reader.integer('height', min: 2, max: _maxSide);
  final cells = reader.list('cells', _decodeCell);
  if (cells.length != width * height) {
    throw ContentFormatException(
      '${reader.path}.cells',
      'expected ${width * height} cells for ${width}x$height, '
          'got ${cells.length}',
    );
  }
  return Puzzle(
    id: reader.slug('id'),
    themeId: reader.slug('theme'),
    format: reader.enumValue('format', PuzzleFormat.values),
    difficulty: reader.integer(
      'difficulty',
      min: Puzzle.minDifficulty,
      max: Puzzle.maxDifficulty,
    ),
    grid: Grid(width: width, height: height, cells: cells),
    entries: reader.list('entries', _decodeEntry, min: 1),
  );
}

Cell _decodeCell(Object? json, String path) {
  final reader = JsonReader(json, path);
  switch (reader.string('t')) {
    case 'L':
      reader.onlyKeys(const {'t'});
      return const LetterCell();
    case 'B':
      reader.onlyKeys(const {'t'});
      return const BlockCell();
    case 'C':
      reader.onlyKeys(const {'t', 'clues'});
      return ClueCell(reader.list('clues', _decodeClueRef, min: 1, max: 2));
    case final other:
      throw ContentFormatException('$path.t', 'unknown cell type "$other"');
  }
}

ClueRef _decodeClueRef(Object? json, String path) {
  final reader = JsonReader(json, path)..onlyKeys(const {'entry', 'arrow'});
  final entry = reader.string('entry');
  if (entry.isEmpty) throw ContentFormatException('$path.entry', 'empty');
  return ClueRef(entry, reader.enumValue('arrow', ClueArrow.values));
}

Entry _decodeEntry(Object? json, String path) {
  final reader = JsonReader(json, path)
    ..onlyKeys(const {'id', 'direction', 'row', 'col', 'answer', 'clue'});
  final id = reader.string('id');
  if (id.isEmpty) throw ContentFormatException('$path.id', 'empty');
  final answer = reader.string('answer');
  if (NormalizedAnswer.tryNormalize(answer) != answer) {
    throw ContentFormatException('$path.answer', 'not normalized: "$answer"');
  }
  return Entry(
    id: id,
    direction: reader.enumValue('direction', Direction.values),
    start: Position(reader.integer('row'), reader.integer('col')),
    answer: NormalizedAnswer(answer),
    clue: reader.string('clue'),
  );
}
