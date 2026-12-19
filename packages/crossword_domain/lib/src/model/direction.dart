/// Direction in which an entry is read.
enum Direction {
  /// Left to right.
  across(0, 1),

  /// Top to bottom.
  down(1, 0);

  new(this.rowDelta, this.colDelta);

  /// Row offset of one step in this direction.
  final int rowDelta;

  /// Column offset of one step in this direction.
  final int colDelta;

  /// The perpendicular direction.
  Direction get other => this == across ? down : across;
}
