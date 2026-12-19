import 'package:crossword_domain/src/model/direction.dart';
import 'package:crossword_domain/src/model/normalized_answer.dart';
import 'package:crossword_domain/src/model/position.dart';
import 'package:meta/meta.dart';

/// One word of the puzzle: its clue, answer and place in the grid.
@immutable
final class Entry {
  /// Creates an entry.
  new({
    required this.id,
    required this.direction,
    required this.start,
    required this.answer,
    required this.clue,
  }) : positions = List.unmodifiable(
         List.generate(answer.length, (i) => start.step(direction, i)),
       );

  /// Unique id inside the puzzle, for example `a1`.
  final String id;

  /// Direction the answer is read.
  final Direction direction;

  /// Square of the first letter.
  final Position start;

  /// The normalized answer.
  final NormalizedAnswer answer;

  /// The clue text shown to the player.
  final String clue;

  /// Squares covered by the answer, in reading order.
  final List<Position> positions;

  /// Number of letters.
  int get length => answer.length;

  /// Index of [position] inside this entry, or -1 if it is not covered.
  int indexOf(Position position) => positions.indexOf(position);

  /// Whether this entry covers [position].
  bool covers(Position position) => indexOf(position) >= 0;

  @override
  bool operator ==(Object other) =>
      other is Entry &&
      other.id == id &&
      other.direction == direction &&
      other.start == start &&
      other.answer == answer &&
      other.clue == clue;

  @override
  int get hashCode => Object.hash(id, direction, start, answer, clue);

  @override
  String toString() => 'Entry($id, ${direction.name}, $start, $answer)';
}
