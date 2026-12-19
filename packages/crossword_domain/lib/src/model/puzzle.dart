import 'package:crossword_domain/src/model/cell.dart';
import 'package:crossword_domain/src/model/direction.dart';
import 'package:crossword_domain/src/model/entry.dart';
import 'package:crossword_domain/src/model/grid.dart';
import 'package:crossword_domain/src/model/position.dart';
import 'package:meta/meta.dart';

/// Layout style of a puzzle.
enum PuzzleFormat {
  /// Clues printed inside the grid, with arrows (Brazilian *diretas*).
  diretas,

  /// Numbered grid with a separate clue list (American style).
  americanas,
}

/// Thrown when a puzzle breaks one of the structural rules.
final class InvalidPuzzleException implements Exception {
  /// Creates the exception with the list of [problems] found.
  const new(this.puzzleId, this.problems);

  /// Id of the rejected puzzle.
  final String puzzleId;

  /// Human-readable description of each rule broken.
  final List<String> problems;

  @override
  String toString() =>
      'InvalidPuzzleException($puzzleId): ${problems.join('; ')}';
}

/// A complete, validated crossword.
///
/// Built only through the factory, which rejects puzzles that break the
/// rules of the contract (see [validate]). Equality is by [id].
@immutable
final class Puzzle {
  /// Validates and creates a puzzle; throws [InvalidPuzzleException].
  factory({
    required String id,
    required String themeId,
    required PuzzleFormat format,
    required int difficulty,
    required Grid grid,
    required List<Entry> entries,
  }) {
    final problems = validate(
      format: format,
      difficulty: difficulty,
      grid: grid,
      entries: entries,
    );
    if (problems.isNotEmpty) throw InvalidPuzzleException(id, problems);

    final solution = <Position, String>{};
    final byPosition = <Position, List<Entry>>{};
    for (final entry in entries) {
      for (final (i, position) in entry.positions.indexed) {
        solution[position] = entry.answer.letterAt(i);
        (byPosition[position] ??= []).add(entry);
      }
    }
    final starts = {for (final e in entries) e.start}.toList()
      ..sort((a, b) => a.compareTo(b));
    final ordered = [...entries]
      ..sort(
        (a, b) => a.direction != b.direction
            ? a.direction.index.compareTo(b.direction.index)
            : a.start.compareTo(b.start),
      );

    return Puzzle._(
      id: id,
      themeId: themeId,
      format: format,
      difficulty: difficulty,
      grid: grid,
      entries: List.unmodifiable(ordered),
      solution: Map.unmodifiable(solution),
      entriesByPosition: Map.unmodifiable({
        for (final MapEntry(:key, :value) in byPosition.entries)
          key: List<Entry>.unmodifiable(value),
      }),
      numbers: Map.unmodifiable({
        for (final (i, start) in starts.indexed) start: i + 1,
      }),
    );
  }

  const new _({
    required this.id,
    required this.themeId,
    required this.format,
    required this.difficulty,
    required this.grid,
    required this.entries,
    required this._solution,
    required this._entriesByPosition,
    required this._numbers,
  });

  /// Lowest allowed difficulty.
  static const minDifficulty = 1;

  /// Highest allowed difficulty.
  static const maxDifficulty = 3;

  /// Shortest allowed answer.
  static const minAnswerLength = 2;

  /// Stable id, for example `brasil-capitais-001`.
  final String id;

  /// Id of the theme the puzzle belongs to.
  final String themeId;

  /// Layout style.
  final PuzzleFormat format;

  /// From [minDifficulty] to [maxDifficulty].
  final int difficulty;

  /// The board.
  final Grid grid;

  /// All entries: across first, then down, each ordered by start square.
  final List<Entry> entries;

  final Map<Position, String> _solution;
  final Map<Position, List<Entry>> _entriesByPosition;
  final Map<Position, int> _numbers;

  /// Every letter square, row by row.
  Iterable<Position> get letterPositions =>
      grid.positions.where(_solution.containsKey);

  /// Number of letter squares.
  int get letterCount => _solution.length;

  /// The correct letter at [position]; throws an [ArgumentError] if it is
  /// not a letter square.
  String solutionAt(Position position) =>
      _solution[position] ??
      (throw ArgumentError.value(position, 'position', 'not a letter cell'));

  /// Whether [position] is a letter square.
  bool isLetter(Position position) => _solution.containsKey(position);

  /// Entries crossing [position] (zero, one or two).
  List<Entry> entriesAt(Position position) =>
      _entriesByPosition[position] ?? const [];

  /// The entry crossing [position] in [direction], if any.
  Entry? entryAt(Position position, Direction direction) {
    for (final entry in entriesAt(position)) {
      if (entry.direction == direction) return entry;
    }
    return null;
  }

  /// The entry with [entryId]; throws an [ArgumentError] if there is none.
  Entry entryById(String entryId) => entries.firstWhere(
    (e) => e.id == entryId,
    orElse: () =>
        throw ArgumentError.value(entryId, 'entryId', 'no such entry'),
  );

  /// Number printed at [position] in the American layout, or `null` if no
  /// entry starts there. Squares are numbered row by row.
  int? numberAt(Position position) => _numbers[position];

  /// Checks the structural rules and returns one message per problem.
  ///
  /// Rules: difficulty in range; at least one entry; unique ids; non-empty
  /// clues; answers of at least [minAnswerLength] letters, inside the grid
  /// and only over letter squares; no repeated answer; crossings agree on
  /// the letter; no two entries of the same direction share a square; every
  /// letter square belongs to an entry; every run of two or more letter
  /// squares in a row or column is exactly one entry, and every entry is a
  /// whole run; in *diretas*, every entry is
  /// pointed to by exactly one clue whose arrow matches its start and
  /// direction; in *americanas*, no clue squares.
  static List<String> validate({
    required PuzzleFormat format,
    required int difficulty,
    required Grid grid,
    required List<Entry> entries,
  }) {
    final problems = <String>[];
    if (difficulty < minDifficulty || difficulty > maxDifficulty) {
      problems.add('difficulty $difficulty out of range');
    }
    if (entries.isEmpty) problems.add('puzzle has no entries');

    final ids = <String>{};
    final answers = <String>{};
    final letters = <Position, String>{};
    final directionsAt = <Position, Set<Direction>>{};
    for (final entry in entries) {
      if (!ids.add(entry.id)) problems.add('duplicate entry id ${entry.id}');
      if (!answers.add(entry.answer.value)) {
        problems.add('duplicate answer ${entry.answer}');
      }
      if (entry.clue.trim().isEmpty) problems.add('entry ${entry.id}: no clue');
      if (entry.length < minAnswerLength) {
        problems.add('entry ${entry.id}: answer too short');
      }
      for (final (i, position) in entry.positions.indexed) {
        if (!grid.contains(position)) {
          problems.add('entry ${entry.id}: $position outside the grid');
          continue;
        }
        if (grid.cellAt(position) is! LetterCell) {
          problems.add('entry ${entry.id}: $position is not a letter cell');
          continue;
        }
        final letter = entry.answer.letterAt(i);
        final previous = letters[position];
        if (previous != null && previous != letter) {
          problems.add(
            'entry ${entry.id}: $position is $letter but crosses $previous',
          );
        }
        letters[position] = letter;
        if (!(directionsAt[position] ??= {}).add(entry.direction)) {
          problems.add(
            'entry ${entry.id}: $position already used ${entry.direction.name}',
          );
        }
      }
    }

    problems.addAll(_runProblems(grid, entries));

    final cluedEntries = <String, int>{};
    final byId = {for (final e in entries) e.id: e};
    for (final position in grid.positions) {
      final cell = grid.cellAt(position);
      switch (cell) {
        case LetterCell():
          if (!letters.containsKey(position)) {
            problems.add('letter cell $position belongs to no entry');
          }
        case BlockCell():
          break;
        case ClueCell(:final clues):
          if (format == PuzzleFormat.americanas) {
            problems.add('clue cell $position in an americanas puzzle');
            continue;
          }
          for (final ref in clues) {
            cluedEntries.update(ref.entryId, (n) => n + 1, ifAbsent: () => 1);
            final entry = byId[ref.entryId];
            if (entry == null) {
              problems.add('clue at $position points to ${ref.entryId}');
            } else if (ref.arrow.startFrom(position) != entry.start ||
                ref.arrow.direction != entry.direction) {
              problems.add(
                'clue at $position: arrow ${ref.arrow.name} does not match '
                'entry ${entry.id}',
              );
            }
          }
      }
    }
    if (format == PuzzleFormat.diretas) {
      for (final entry in entries) {
        final count = cluedEntries[entry.id] ?? 0;
        if (count != 1) {
          problems.add('entry ${entry.id} has $count clue cells, expected 1');
        }
      }
    }
    return problems;
  }

  /// Checks that runs of letter squares and entries match one to one, so
  /// that no unclued "word" appears and numbering is unambiguous.
  static List<String> _runProblems(Grid grid, List<Entry> entries) {
    final problems = <String>[];
    final byStart = {for (final e in entries) (e.direction, e.start): e};
    bool isLetter(Position p) =>
        grid.contains(p) && grid.cellAt(p) is LetterCell;
    for (final direction in Direction.values) {
      for (final position in grid.positions) {
        if (!isLetter(position)) continue;
        if (isLetter(position.step(direction, -1))) continue;
        var length = 1;
        while (isLetter(position.step(direction, length))) {
          length++;
        }
        if (length < minAnswerLength) continue;
        final entry = byStart[(direction, position)];
        if (entry == null || entry.length != length) {
          problems.add(
            'run of $length letters at $position ${direction.name} '
            'is not an entry',
          );
        }
      }
    }
    for (final entry in entries) {
      final before = entry.start.step(entry.direction, -1);
      final after = entry.start.step(entry.direction, entry.length);
      if (isLetter(before) || isLetter(after)) {
        problems.add('entry ${entry.id} is not a whole run of letters');
      }
    }
    return problems;
  }

  @override
  bool operator ==(Object other) => other is Puzzle && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Puzzle($id)';
}
