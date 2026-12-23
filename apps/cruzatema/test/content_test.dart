import 'package:cruzatema/features/play/infrastructure/asset_puzzle_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Checks the bundled content as the app reads it: every puzzle listed in
/// the index loads from the real asset bundle. Fails when a theme folder is
/// missing from the `assets:` list in pubspec.yaml.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every bundled puzzle loads', () async {
    final repository = AssetPuzzleRepository(rootBundle);
    final index = await repository.index();
    for (final theme in index.themes) {
      final puzzles = await repository.puzzlesOf(theme.id);
      expect(puzzles, isNotEmpty, reason: 'theme ${theme.id}');
      for (final summary in puzzles) {
        final puzzle = await repository.byId(summary.id);
        expect(puzzle.themeId, theme.id);
        expect(puzzle.format, summary.format);
        expect(puzzle.difficulty, summary.difficulty);
      }
    }
    for (final id in index.dailyPool) {
      expect(index.paths, contains(id));
    }
  });
}
