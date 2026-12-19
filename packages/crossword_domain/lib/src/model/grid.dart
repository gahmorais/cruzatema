import 'package:crossword_domain/src/model/cell.dart';
import 'package:crossword_domain/src/model/position.dart';
import 'package:meta/meta.dart';

/// The rectangular board, row by row.
@immutable
final class Grid {
  /// Creates a grid; [cells] must have `width * height` items, row by row.
  new({required this.width, required this.height, required List<Cell> cells})
    : cells = List.unmodifiable(cells) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError('Grid size must be positive: ${width}x$height');
    }
    if (cells.length != width * height) {
      throw ArgumentError(
        'Expected ${width * height} cells for ${width}x$height, '
        'got ${cells.length}',
      );
    }
  }

  /// Number of columns.
  final int width;

  /// Number of rows.
  final int height;

  /// All squares, row by row.
  final List<Cell> cells;

  /// Whether [position] is inside the grid.
  bool contains(Position position) =>
      position.row >= 0 &&
      position.row < height &&
      position.col >= 0 &&
      position.col < width;

  /// The square at [position]; throws a [RangeError] if outside the grid.
  Cell cellAt(Position position) {
    if (!contains(position)) {
      throw RangeError('$position is outside the ${width}x$height grid');
    }
    return cells[position.row * width + position.col];
  }

  /// Every position, row by row.
  Iterable<Position> get positions sync* {
    for (var row = 0; row < height; row++) {
      for (var col = 0; col < width; col++) {
        yield Position(row, col);
      }
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Grid &&
      other.width == width &&
      other.height == height &&
      Iterable<int>.generate(cells.length)
          .every((i) => other.cells[i] == cells[i]);

  @override
  int get hashCode => Object.hash(width, height, Object.hashAll(cells));
}
