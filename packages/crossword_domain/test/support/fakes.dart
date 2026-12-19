import 'package:crossword_domain/crossword_domain.dart';

final class FakeClock implements Clock {
  new(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

final class FakePuzzleRepository implements PuzzleRepository {
  new({this.puzzles = const {}, this.pool = const []});

  final Map<String, Puzzle> puzzles;
  final List<String> pool;
  final requested = <String>[];

  @override
  Future<Puzzle> byId(String puzzleId) async {
    requested.add(puzzleId);
    return puzzles[puzzleId] ?? (throw StateError('no $puzzleId'));
  }

  @override
  Future<List<String>> dailyPool() async => pool;

  @override
  Future<List<PuzzleSummary>> puzzlesOf(String themeId) async => [];

  @override
  Future<List<PuzzleTheme>> themes() async => [];
}
