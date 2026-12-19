import 'package:crossword_domain/src/model/puzzle.dart';
import 'package:meta/meta.dart';

/// Light description of a puzzle for catalog lists, without the grid.
@immutable
final class PuzzleSummary {
  /// Creates a summary.
  const new({
    required this.id,
    required this.themeId,
    required this.format,
    required this.difficulty,
  });

  /// Puzzle id.
  final String id;

  /// Theme id.
  final String themeId;

  /// Layout style.
  final PuzzleFormat format;

  /// Difficulty, see `Puzzle.difficulty`.
  final int difficulty;

  @override
  bool operator ==(Object other) =>
      other is PuzzleSummary &&
      other.id == id &&
      other.themeId == themeId &&
      other.format == format &&
      other.difficulty == difficulty;

  @override
  int get hashCode => Object.hash(id, themeId, format, difficulty);

  @override
  String toString() => 'PuzzleSummary($id)';
}
