import 'package:meta/meta.dart';

/// A theme grouping puzzles, such as "Brasil – capitais e estados".
///
/// Named `PuzzleTheme` instead of `Theme` to avoid clashing with Flutter's
/// `Theme` in the app.
@immutable
final class PuzzleTheme {
  /// Creates a theme.
  const new({required this.id, required this.name, required this.description});

  /// Stable id, also the dataset file name (`brasil-capitais`).
  final String id;

  /// Display name.
  final String name;

  /// Short description.
  final String description;

  @override
  bool operator ==(Object other) =>
      other is PuzzleTheme &&
      other.id == id &&
      other.name == name &&
      other.description == description;

  @override
  int get hashCode => Object.hash(id, name, description);

  @override
  String toString() => 'PuzzleTheme($id)';
}
