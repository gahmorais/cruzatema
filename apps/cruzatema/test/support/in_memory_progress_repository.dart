import 'package:crossword_domain/crossword_domain.dart';

/// Keeps progress in memory only.
///
/// Test fake.
final class InMemoryProgressRepository implements ProgressRepository {
  final _store = <ProgressKey, PuzzleProgress>{};

  @override
  Future<PuzzleProgress?> load(ProgressKey key) async => _store[key];

  @override
  Future<void> save(ProgressKey key, PuzzleProgress progress) async =>
      _store[key] = progress;

  @override
  Future<Map<ProgressKey, PuzzleProgress>> all() async => Map.of(_store);
}
