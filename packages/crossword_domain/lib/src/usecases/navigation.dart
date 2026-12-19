import 'package:crossword_domain/src/model/direction.dart';
import 'package:crossword_domain/src/model/entry.dart';
import 'package:crossword_domain/src/model/position.dart';
import 'package:crossword_domain/src/model/puzzle.dart';
import 'package:crossword_domain/src/model/puzzle_progress.dart';

/// Direction to use after the player taps [tapped].
///
/// Tapping the square already selected ([current]) switches to the other
/// direction when an entry runs that way. Otherwise the current
/// [direction] is kept if an entry runs that way at [tapped], or switched
/// if only the other one does.
Direction directionAfterTap(
  Puzzle puzzle,
  Position tapped, {
  required Position? current,
  required Direction direction,
}) {
  final hasCurrent = puzzle.entryAt(tapped, direction) != null;
  final hasOther = puzzle.entryAt(tapped, direction.other) != null;
  if (tapped == current && hasOther) return direction.other;
  if (hasCurrent || !hasOther) return direction;
  return direction.other;
}

/// The square after [from] in [entry], or `null` at the end.
Position? nextPosition(Entry entry, Position from) {
  final i = entry.indexOf(from);
  return i >= 0 && i + 1 < entry.length ? entry.positions[i + 1] : null;
}

/// The square before [from] in [entry], or `null` at the start.
Position? previousPosition(Entry entry, Position from) {
  final i = entry.indexOf(from);
  return i > 0 ? entry.positions[i - 1] : null;
}

/// The first empty square after [from] in [entry], or `null` if there is
/// none.
Position? nextEmptyPosition(
  Entry entry,
  Position from,
  PuzzleProgress progress,
) {
  final i = entry.indexOf(from);
  if (i < 0) return null;
  for (final position in entry.positions.skip(i + 1)) {
    if (!progress.filled.containsKey(position)) return position;
  }
  return null;
}

/// The first empty square of [entry], or its start if it is full.
Position firstEmptyPosition(Entry entry, PuzzleProgress progress) =>
    entry.positions.firstWhere(
      (p) => !progress.filled.containsKey(p),
      orElse: () => entry.start,
    );

/// The entry after [current] (or before it, if [backwards]) in the
/// puzzle's order, skipping entries that are completely filled. If every
/// other entry is full, returns the adjacent one.
Entry nextEntry(
  Puzzle puzzle,
  Entry current,
  PuzzleProgress progress, {
  bool backwards = false,
}) {
  final entries = puzzle.entries;
  final start = entries.indexOf(current);
  final step = backwards ? -1 : 1;
  final count = entries.length;
  for (var k = 1; k < count; k++) {
    final candidate = entries[(start + step * k) % count];
    if (!candidate.positions.every(progress.filled.containsKey)) {
      return candidate;
    }
  }
  return entries[(start + step) % count];
}
