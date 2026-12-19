import 'package:meta/meta.dart';

/// Something that happened in a puzzle and that policies (ads, stats) may
/// react to. The UI never decides on ads: it forwards these events.
@immutable
sealed class DomainEvent {
  const new(this.puzzleId);

  /// Puzzle the event refers to.
  final String puzzleId;
}

/// The player opened a puzzle that was not completed.
final class PuzzleStarted extends DomainEvent {
  /// Creates the event.
  const new(super.puzzleId);

  @override
  bool operator ==(Object other) =>
      other is PuzzleStarted && other.puzzleId == puzzleId;

  @override
  int get hashCode => Object.hash(PuzzleStarted, puzzleId);
}

/// The player asked for a hint; a `HintPolicy` decides how to grant it.
final class HintRequested extends DomainEvent {
  /// Creates the event.
  const new(super.puzzleId, this.kind);

  /// What the player wants revealed.
  final HintKind kind;

  @override
  bool operator ==(Object other) =>
      other is HintRequested &&
      other.puzzleId == puzzleId &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(HintRequested, puzzleId, kind);
}

/// The last square was filled correctly.
final class PuzzleCompleted extends DomainEvent {
  /// Creates the event.
  const new(super.puzzleId, {required this.elapsed, required this.hintsUsed});

  /// Total play time.
  final Duration elapsed;

  /// Hints used in the puzzle.
  final int hintsUsed;

  @override
  bool operator ==(Object other) =>
      other is PuzzleCompleted &&
      other.puzzleId == puzzleId &&
      other.elapsed == elapsed &&
      other.hintsUsed == hintsUsed;

  @override
  int get hashCode =>
      Object.hash(PuzzleCompleted, puzzleId, elapsed, hintsUsed);
}

/// What a hint reveals.
enum HintKind {
  /// One letter.
  letter,

  /// A whole entry.
  entry,
}
