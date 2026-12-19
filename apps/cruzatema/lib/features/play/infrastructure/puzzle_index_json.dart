import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/play/infrastructure/json_reader.dart';

/// Contents of `assets/puzzles/index.json`: themes, puzzles and the daily
/// pool, as listed by `tools/crossword-gen`.
final class PuzzleIndex {
  /// Creates an index.
  new({
    required List<PuzzleTheme> themes,
    required Map<String, List<PuzzleSummary>> puzzlesByTheme,
    required Map<String, String> paths,
    required List<String> dailyPool,
  }) : themes = List.unmodifiable(themes),
       puzzlesByTheme = Map.unmodifiable({
         for (final MapEntry(:key, :value) in puzzlesByTheme.entries)
           key: List<PuzzleSummary>.unmodifiable(value),
       }),
       paths = Map.unmodifiable(paths),
       dailyPool = List.unmodifiable(dailyPool);

  /// Themes in display order.
  final List<PuzzleTheme> themes;

  /// Puzzles of each theme, in display order.
  final Map<String, List<PuzzleSummary>> puzzlesByTheme;

  /// File of each puzzle, relative to `assets/puzzles/`.
  final Map<String, String> paths;

  /// Daily pool, in its fixed order.
  final List<String> dailyPool;
}

/// Reads `index.json`, following `schema/index.v1.schema.json`.
///
/// Throws a [ContentFormatException] if the file breaks the contract,
/// including duplicated ids and daily-pool ids that are not listed.
PuzzleIndex decodePuzzleIndex(Object? json) {
  final reader = JsonReader(json);
  final version = reader.raw('schemaVersion');
  if (version != 1) throw UnsupportedSchemaVersionException(version);
  reader.onlyKeys(const {'schemaVersion', 'themes', 'dailyPool'});

  final themes = <PuzzleTheme>[];
  final puzzlesByTheme = <String, List<PuzzleSummary>>{};
  final paths = <String, String>{};
  final themeIds = <String>{};

  reader.list('themes', (json, path) {
    final theme = JsonReader(json, path)
      ..onlyKeys(const {'id', 'name', 'description', 'puzzles'});
    final id = theme.slug('id');
    if (!themeIds.add(id)) {
      throw ContentFormatException('$path.id', 'duplicate theme "$id"');
    }
    themes.add(
      PuzzleTheme(
        id: id,
        name: theme.string('name'),
        description: theme.string('description'),
      ),
    );
    puzzlesByTheme[id] = theme.list('puzzles', (json, path) {
      final puzzle = JsonReader(json, path)
        ..onlyKeys(const {'id', 'format', 'difficulty', 'path'});
      final puzzleId = puzzle.slug('id');
      final file = puzzle.string('path');
      if (!_path.hasMatch(file)) {
        throw ContentFormatException('$path.path', 'invalid path "$file"');
      }
      if (paths.containsKey(puzzleId)) {
        throw ContentFormatException(
          '$path.id',
          'duplicate puzzle "$puzzleId"',
        );
      }
      paths[puzzleId] = file;
      return PuzzleSummary(
        id: puzzleId,
        themeId: id,
        format: puzzle.enumValue('format', PuzzleFormat.values),
        difficulty: puzzle.integer(
          'difficulty',
          min: Puzzle.minDifficulty,
          max: Puzzle.maxDifficulty,
        ),
      );
    });
    return id;
  });

  final dailyPool = reader.list('dailyPool', (json, path) {
    if (json is! String) {
      throw ContentFormatException(path, 'expected a string');
    }
    if (!paths.containsKey(json)) {
      throw ContentFormatException(path, 'unknown puzzle "$json"');
    }
    return json;
  });

  return PuzzleIndex(
    themes: themes,
    puzzlesByTheme: puzzlesByTheme,
    paths: paths,
    dailyPool: dailyPool,
  );
}

final _path = RegExp(r'^[a-z0-9-]+/[a-z0-9-]+\.json$');
