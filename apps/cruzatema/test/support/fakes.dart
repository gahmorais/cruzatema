import 'dart:convert';
import 'dart:io';

import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/play/infrastructure/puzzle_json.dart';

/// Reads a valid fixture shared with the generator (`schema/fixtures`).
Puzzle fixture(String name) => decodePuzzle(
  jsonDecode(File('../../schema/fixtures/valid/$name.json').readAsStringSync()),
);

final class FakePuzzleRepository implements PuzzleRepository {
  new(List<Puzzle> puzzles) : _puzzles = {for (final p in puzzles) p.id: p};

  final Map<String, Puzzle> _puzzles;

  @override
  Future<Puzzle> byId(String puzzleId) async =>
      _puzzles[puzzleId] ?? (throw ArgumentError(puzzleId));

  @override
  Future<List<String>> dailyPool() async => _puzzles.keys.toList();

  @override
  Future<List<PuzzleSummary>> puzzlesOf(String themeId) async => [
    for (final p in _puzzles.values)
      if (p.themeId == themeId)
        PuzzleSummary(
          id: p.id,
          themeId: p.themeId,
          format: p.format,
          difficulty: p.difficulty,
        ),
  ];

  @override
  Future<List<PuzzleTheme>> themes() async => [
    if (_puzzles.isNotEmpty)
      const PuzzleTheme(id: 'teste', name: 'Teste', description: 'Fixtures'),
  ];
}

final class FakeClock implements Clock {
  new(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

final class FakeHintPolicy implements HintPolicy {
  HintDecision decision = const HintGranted(HintSource.rewardedAd);
  final requests = <HintRequested>[];

  @override
  Future<HintDecision> requestHint(HintRequested request) async {
    requests.add(request);
    return decision;
  }
}
