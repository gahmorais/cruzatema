import 'package:crossword_domain/crossword_domain.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';
import '../../support/in_memory_progress_repository.dart';

const id = 'teste-americanas-001';

PuzzleProgress solved(DateTime at) =>
    PuzzleProgress(puzzleId: id, completedAt: at);

void main() {
  testWidgets('shows the date, the puzzle and a play button', (tester) async {
    await pumpApp(tester, [fixture('americanas-3x3')]);
    expect(
      find.text('domingo, 20 de dezembro · Americanas · fácil'),
      findsOneWidget,
    );
    expect(find.text('Jogar'), findsOneWidget);
    expect(
      find.text('Resolva hoje para começar uma sequência'),
      findsOneWidget,
    );
  });

  testWidgets('solving today starts the streak', (tester) async {
    final store = await pumpApp(tester, [fixture('americanas-3x3')]);
    await tester.tap(find.text('Jogar'));
    await tester.pumpAndSettle();
    expect(find.text('Desafio do dia'), findsOneWidget);
    await typeOnKeyboard(tester, solveAmericanas);
    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text('Resolvido hoje'), findsOneWidget);
    expect(find.text('Sequência de 1 dia'), findsOneWidget);
    expect(
      (await store.load(const ProgressKey.daily(id, '2026-12-20')))
          ?.isCompleted,
      isTrue,
    );
    // The theme progress is separate.
    expect(await store.load(const ProgressKey.puzzle(id)), isNull);
  });

  testWidgets('an unfinished attempt continues', (tester) async {
    await pumpApp(tester, [fixture('americanas-3x3')]);
    await tester.tap(find.text('Jogar'));
    await tester.pumpAndSettle();
    await typeOnKeyboard(tester, 'MA');
    await goBack(tester);
    expect(find.text('Continuar'), findsOneWidget);
  });

  testWidgets('counts past days and the record', (tester) async {
    final store = InMemoryProgressRepository();
    for (final day in ['2026-12-10', '2026-12-11', '2026-12-12']) {
      await store.save(ProgressKey.daily(id, day), solved(DateTime.parse(day)));
    }
    for (final day in ['2026-12-18', '2026-12-19']) {
      await store.save(ProgressKey.daily(id, day), solved(DateTime.parse(day)));
    }
    await pumpApp(tester, [fixture('americanas-3x3')], progress: store);
    expect(find.text('Sequência de 2 dias'), findsOneWidget);
    expect(find.text('Recorde: 3 dias'), findsOneWidget);
    expect(find.text('Jogar'), findsOneWidget);
  });

  testWidgets('a solved theme puzzle is fresh as the daily', (tester) async {
    final store = InMemoryProgressRepository();
    await store.save(const ProgressKey.puzzle(id), solved(DateTime(2026, 12)));
    await pumpApp(tester, [fixture('americanas-3x3')], progress: store);
    expect(find.text('Jogar'), findsOneWidget);
  });

  testWidgets('no daily pool hides nothing else', (tester) async {
    await pumpApp(tester, [fixture('americanas-3x3')]);
    expect(find.text('Temas'), findsOneWidget);
  });
}
