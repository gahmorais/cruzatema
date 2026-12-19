import 'package:crossword_domain/src/model/direction.dart';
import 'package:crossword_domain/src/model/position.dart';
import 'package:meta/meta.dart';

/// A square of the grid.
///
/// The solution letter is not stored in the cell: it comes from the entries
/// that cross it (see `Puzzle.solutionAt`).
@immutable
sealed class Cell {
  const new();
}

/// A square where the player writes one letter.
final class LetterCell extends Cell {
  /// Creates a letter cell.
  const new();

  @override
  bool operator ==(Object other) => other is LetterCell;

  @override
  int get hashCode => (LetterCell).hashCode;

  @override
  String toString() => 'LetterCell';
}

/// A blocked (black) square.
final class BlockCell extends Cell {
  /// Creates a blocked cell.
  const new();

  @override
  bool operator ==(Object other) => other is BlockCell;

  @override
  int get hashCode => (BlockCell).hashCode;

  @override
  String toString() => 'BlockCell';
}

/// A square holding one or two clues, used by the *diretas* format.
final class ClueCell extends Cell {
  /// Creates a clue cell; [clues] must have one or two items.
  new(List<ClueRef> clues) : clues = List.unmodifiable(clues) {
    if (clues.isEmpty || clues.length > 2) {
      throw ArgumentError.value(clues, 'clues', 'must have 1 or 2 items');
    }
  }

  /// The clues printed in this square, each pointing to an entry.
  final List<ClueRef> clues;

  @override
  bool operator ==(Object other) =>
      other is ClueCell &&
      other.clues.length == clues.length &&
      Iterable<int>.generate(clues.length)
          .every((i) => other.clues[i] == clues[i]);

  @override
  int get hashCode => Object.hashAll(clues);

  @override
  String toString() => 'ClueCell($clues)';
}

/// Where the answer of a clue starts, relative to its clue cell, and which
/// way it runs.
enum ClueArrow {
  /// Starts in the square to the right and runs across (→).
  right(0, 1, Direction.across),

  /// Starts in the square below and runs down (↓).
  down(1, 0, Direction.down),

  /// Starts in the square below and runs across (↳).
  downThenRight(1, 0, Direction.across),

  /// Starts in the square to the right and runs down (↴).
  rightThenDown(0, 1, Direction.down);

  new(this._rowOffset, this._colOffset, this.direction);

  final int _rowOffset;
  final int _colOffset;

  /// Direction of the answer.
  final Direction direction;

  /// First square of the answer for a clue printed at [clueAt].
  Position startFrom(Position clueAt) =>
      Position(clueAt.row + _rowOffset, clueAt.col + _colOffset);
}

/// A clue printed in a [ClueCell], pointing to the entry it describes.
@immutable
final class ClueRef {
  /// Creates a reference to the entry [entryId] with the given [arrow].
  const new(this.entryId, this.arrow);

  /// Id of the entry this clue describes.
  final String entryId;

  /// Where the answer starts and which way it runs.
  final ClueArrow arrow;

  @override
  bool operator ==(Object other) =>
      other is ClueRef && other.entryId == entryId && other.arrow == arrow;

  @override
  int get hashCode => Object.hash(entryId, arrow);

  @override
  String toString() => 'ClueRef($entryId, ${arrow.name})';
}
