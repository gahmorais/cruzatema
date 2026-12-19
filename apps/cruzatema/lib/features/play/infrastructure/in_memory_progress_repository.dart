import 'package:crossword_domain/crossword_domain.dart';

/// Keeps progress in memory only.
///
/// Temporary until the Drift repository (phase F5); also used in tests.
final class InMemoryProgressRepository implements ProgressRepository {
  final _store = <String, PuzzleProgress>{};

  @override
  Future<PuzzleProgress?> load(String puzzleId) async => _store[puzzleId];

  @override
  Future<void> save(PuzzleProgress progress) async =>
      _store[progress.puzzleId] = progress;

  @override
  Future<List<PuzzleProgress>> all() async => _store.values.toList();
}
