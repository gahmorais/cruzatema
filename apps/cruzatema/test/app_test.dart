import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/catalog/presentation/theme_screen.dart';
import 'package:cruzatema/features/play/presentation/play_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';
import 'support/fakes.dart';
import 'support/in_memory_progress_repository.dart';

void main() {
  testWidgets('home shows the daily challenge and the themes', (tester) async {
    await pumpApp(tester, [
      fixture('americanas-3x3'),
      fixture('diretas-bent-arrows'),
    ]);
    expect(find.text('Desafio do dia'), findsOneWidget);
    expect(find.text('Temas'), findsOneWidget);
    expect(find.text('Teste'), findsOneWidget);
    expect(find.text('0 de 2 concluídos'), findsOneWidget);
  });

  testWidgets('a theme lists puzzles by difficulty with their status', (
    tester,
  ) async {
    await pumpApp(tester, [
      fixture('americanas-3x3'),
      fixture('diretas-bent-arrows'),
    ]);
    await tester.tap(find.text('Teste'));
    await tester.pumpAndSettle();
    expect(find.byType(ThemeScreen), findsOneWidget);
    expect(find.text('Fácil'), findsOneWidget);
    expect(find.text('Difícil'), findsOneWidget);
    expect(find.text('Médio'), findsNothing);
    expect(find.text('Americanas'), findsOneWidget);
    expect(find.text('Diretas'), findsOneWidget);
  });

  testWidgets('playing updates the theme list and the home', (tester) async {
    await pumpApp(tester, [
      fixture('americanas-3x3'),
      fixture('diretas-bent-arrows'),
    ]);
    await tester.tap(find.text('Teste'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Puzzle 1'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayScreen), findsOneWidget);

    await typeOnKeyboard(tester, 'MA');
    await goBack(tester);
    expect(find.text('Em andamento'), findsOneWidget);

    await tester.tap(find.text('Puzzle 1'));
    await tester.pumpAndSettle();
    await typeOnKeyboard(tester, 'RUVAEU');
    expect(find.text('Parabéns!'), findsOneWidget);
    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();
    expect(find.byType(ThemeScreen), findsOneWidget);
    expect(find.textContaining('Resolvido em'), findsOneWidget);

    await goBack(tester);
    expect(find.text('1 de 2 concluídos'), findsOneWidget);
  });

  testWidgets('home says when there is no content', (tester) async {
    await pumpApp(tester, []);
    expect(find.text('Nenhum puzzle disponível ainda.'), findsOneWidget);
  });

  testWidgets('completed puzzles count on the theme card', (tester) async {
    final store = InMemoryProgressRepository();
    await store.save(
      const ProgressKey.puzzle('teste-americanas-001'),
      PuzzleProgress(
        puzzleId: 'teste-americanas-001',
        completedAt: DateTime(2026, 12, 20),
      ),
    );
    // A daily attempt does not count for the theme.
    await store.save(
      const ProgressKey.daily('teste-diretas-002', '2026-12-19'),
      PuzzleProgress(
        puzzleId: 'teste-diretas-002',
        completedAt: DateTime(2026, 12, 19),
      ),
    );
    await pumpApp(tester, [
      fixture('americanas-3x3'),
      fixture('diretas-bent-arrows'),
    ], progress: store);
    expect(find.text('1 de 2 concluídos'), findsOneWidget);
  });
}
