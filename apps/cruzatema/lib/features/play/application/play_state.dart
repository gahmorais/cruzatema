import 'package:crossword_domain/crossword_domain.dart';
import 'package:meta/meta.dart';

/// What a square looks like, for one grid cell widget.
enum CellKind {
  /// Square for a letter.
  letter,

  /// Blocked square.
  block,

  /// Square holding clues (diretas).
  clue,
}

/// Everything one cell widget needs; compared by value so that each cell
/// rebuilds only when its own view changes.
@immutable
final class CellView {
  /// Creates a view.
  const new({
    required this.kind,
    this.letter,
    this.number,
    this.selected = false,
    this.inActiveEntry = false,
    this.wrong = false,
    this.revealed = false,
    this.arrows = const [],
    this.holdsActiveClue = false,
  });

  /// Kind of square.
  final CellKind kind;

  /// Letter filled in, if any.
  final String? letter;

  /// Number printed in the corner (americanas).
  final int? number;

  /// Whether this is the selected square.
  final bool selected;

  /// Whether this square belongs to the active entry.
  final bool inActiveEntry;

  /// Whether the last check marked this square wrong.
  final bool wrong;

  /// Whether a hint revealed this square.
  final bool revealed;

  /// Arrows of the clues in this square (clue squares only).
  final List<ClueArrow> arrows;

  /// Whether this clue square holds the clue of the active entry.
  final bool holdsActiveClue;

  @override
  bool operator ==(Object other) =>
      other is CellView &&
      other.kind == kind &&
      other.letter == letter &&
      other.number == number &&
      other.selected == selected &&
      other.inActiveEntry == inActiveEntry &&
      other.wrong == wrong &&
      other.revealed == revealed &&
      other.holdsActiveClue == holdsActiveClue &&
      other.arrows.length == arrows.length &&
      Iterable<int>.generate(arrows.length)
          .every((i) => other.arrows[i] == arrows[i]);

  @override
  int get hashCode => Object.hash(
    kind,
    letter,
    number,
    selected,
    inActiveEntry,
    wrong,
    revealed,
    holdsActiveClue,
    Object.hashAll(arrows),
  );
}

/// State of the play screen.
@immutable
final class PlayState {
  /// Creates a state.
  const new({
    required this.puzzle,
    required this.progress,
    required this.selected,
    required this.direction,
  });

  /// Starts at the first entry that still has empty squares.
  factory initial(Puzzle puzzle, PuzzleProgress progress) {
    final entry = puzzle.entries.firstWhere(
      (e) => !e.positions.every(progress.filled.containsKey),
      orElse: () => puzzle.entries.first,
    );
    return PlayState(
      puzzle: puzzle,
      progress: progress,
      selected: firstEmptyPosition(entry, progress),
      direction: entry.direction,
    );
  }

  /// The puzzle being played.
  final Puzzle puzzle;

  /// The player's progress.
  final PuzzleProgress progress;

  /// Selected square (always a letter square).
  final Position selected;

  /// Direction of typing.
  final Direction direction;

  /// The entry being typed: the one crossing [selected] in [direction].
  Entry get activeEntry =>
      puzzle.entryAt(selected, direction) ?? puzzle.entriesAt(selected).first;

  /// Whether the puzzle was solved.
  bool get isCompleted => progress.isCompleted;

  /// Whether every square is filled but the puzzle is not solved: some
  /// letters are wrong (and marked).
  bool get isFilledWithErrors => !isCompleted && isFilled(puzzle, progress);

  /// Returns a copy with the given fields replaced.
  PlayState copyWith({
    PuzzleProgress? progress,
    Position? selected,
    Direction? direction,
  }) => PlayState(
    puzzle: puzzle,
    progress: progress ?? this.progress,
    selected: selected ?? this.selected,
    direction: direction ?? this.direction,
  );

  /// The view of the square at [position].
  CellView cellView(Position position) {
    final active = activeEntry;
    switch (puzzle.grid.cellAt(position)) {
      case BlockCell():
        return const CellView(kind: CellKind.block);
      case ClueCell(:final clues):
        return CellView(
          kind: CellKind.clue,
          arrows: [for (final c in clues) c.arrow],
          holdsActiveClue:
              !isCompleted && clues.any((c) => c.entryId == active.id),
        );
      case LetterCell():
        return CellView(
          kind: CellKind.letter,
          letter: progress.letterAt(position),
          number: puzzle.format == PuzzleFormat.americanas
              ? puzzle.numberAt(position)
              : null,
          selected: !isCompleted && position == selected,
          inActiveEntry: !isCompleted && active.covers(position),
          wrong: progress.wrong.contains(position),
          revealed: progress.revealed.contains(position),
        );
    }
  }
}
