import 'package:crossword_domain/src/model/direction.dart';
import 'package:meta/meta.dart';

/// Zero-based coordinate of a cell in a grid.
@immutable
final class Position {
  /// Creates the position at [row] and [col].
  const new(this.row, this.col);

  /// Zero-based row.
  final int row;

  /// Zero-based column.
  final int col;

  /// The position [steps] cells away from this one along [direction].
  Position step(Direction direction, [int steps = 1]) => Position(
    row + direction.rowDelta * steps,
    col + direction.colDelta * steps,
  );

  /// Orders positions row by row, then column by column.
  int compareTo(Position other) =>
      row != other.row ? row.compareTo(other.row) : col.compareTo(other.col);

  @override
  bool operator ==(Object other) =>
      other is Position && other.row == row && other.col == col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => 'Position($row, $col)';
}
