import 'package:cruzatema/app/app.dart';
import 'package:cruzatema/app/labels.dart';
import 'package:cruzatema/app/ports.dart';
import 'package:cruzatema/app/router.dart';
import 'package:cruzatema/features/play/presentation/grid_cell.dart';
import 'package:cruzatema/features/play/presentation/play_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../../../support/in_memory_progress_repository.dart';
import '../../../support/monetization_fakes.dart';

Future<ProviderContainer> pumpPlay(WidgetTester tester, String id) async {
  final container = ProviderContainer(
    overrides: [
      puzzleRepositoryProvider.overrideWithValue(
        FakePuzzleRepository([
          fixture('americanas-3x3'),
          fixture('diretas-straight-arrows'),
        ]),
      ),
      progressRepositoryProvider.overrideWithValue(
        InMemoryProgressRepository(),
      ),
      hintPolicyProvider.overrideWithValue(FakeHintPolicy()),
      ...MonetizationFakes().overrides,
      clockProvider.overrideWithValue(FakeClock(DateTime(2026))),
    ],
  );
  addTearDown(container.dispose);
  container.read(appRouterProvider).go('/play/$id');
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const CruzaTemaApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Finder cell(int row, int col) => find.byKey(ValueKey('cell-$row-$col'));

String clue(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('active-clue'))).data!;

void main() {
  testWidgets('shows the grid, the active clue and the keyboard', (
    tester,
  ) async {
    await pumpPlay(tester, 'teste-americanas-001');
    expect(find.byType(GridCell), findsNWidgets(9));
    expect(clue(tester), 'Grande extensão de água salgada');
    expect(find.text('Q'), findsOneWidget);
    expect(find.text('1 Horizontal'), findsOneWidget);
    expect(find.text('Americanas · fácil'), findsOneWidget);
  });

  testWidgets('typing on the keyboard fills the grid', (tester) async {
    await pumpPlay(tester, 'teste-americanas-001');
    await tester.tap(find.text('M'));
    await tester.tap(find.text('A'));
    await tester.pump();
    expect(
      find.descendant(of: cell(0, 0), matching: find.text('M')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: cell(0, 1), matching: find.text('A')),
      findsOneWidget,
    );
  });

  testWidgets('tapping a square twice switches the clue', (tester) async {
    await pumpPlay(tester, 'teste-americanas-001');
    await tester.tap(cell(0, 2));
    await tester.pump();
    expect(clue(tester), 'Grande extensão de água salgada');
    await tester.tap(cell(0, 0));
    await tester.pump();
    await tester.tap(cell(0, 0));
    await tester.pump();
    expect(clue(tester), 'Pronome possessivo da 1ª pessoa');
    expect(find.text('1 Vertical'), findsOneWidget);
  });

  testWidgets('clue bar arrows move between entries', (tester) async {
    await pumpPlay(tester, 'teste-americanas-001');
    await tester.tap(find.byTooltip('Próxima dica'));
    await tester.pump();
    expect(clue(tester), 'Fruta usada no vinho');
    await tester.tap(find.byTooltip('Dica anterior'));
    await tester.pump();
    expect(clue(tester), 'Grande extensão de água salgada');
  });

  testWidgets('completing shows the summary and goes home', (tester) async {
    await pumpPlay(tester, 'teste-americanas-001');
    for (final letter in 'MARUVAEU'.split('')) {
      await tester.tap(find.text(letter).last);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Parabéns!'), findsOneWidget);
    expect(find.textContaining('sem usar dicas'), findsOneWidget);
    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayScreen), findsNothing);
  });

  testWidgets('a full grid with errors says so instead of finishing', (
    tester,
  ) async {
    await pumpPlay(tester, 'teste-americanas-001');
    for (final letter in 'MARUVAEX'.split('')) {
      await tester.tap(find.text(letter).last);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Parabéns!'), findsNothing);
    expect(
      find.text(
        'A grade está completa, mas há letras erradas. '
        'Elas estão marcadas em vermelho.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('hints come from the menu', (tester) async {
    await pumpPlay(tester, 'teste-americanas-001');
    await tester.tap(find.byTooltip('Ajuda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revelar palavra'));
    await tester.pumpAndSettle();
    for (final (col, letter) in [(0, 'M'), (1, 'A'), (2, 'R')]) {
      expect(
        find.descendant(of: cell(0, col), matching: find.text(letter)),
        findsOneWidget,
      );
    }
  });

  testWidgets('diretas show clue squares and read them out', (tester) async {
    await pumpPlay(tester, 'teste-diretas-001');
    expect(find.bySemanticsLabel('casa de dica'), findsOneWidget);
    expect(find.bySemanticsLabel('casa bloqueada'), findsNWidgets(4));
    expect(find.bySemanticsLabel('Linha 1, coluna 2, vazia'), findsOneWidget);
    expect(find.text('Horizontal'), findsOneWidget);
  });

  testWidgets('hardware keys type and erase', (tester) async {
    await pumpPlay(tester, 'teste-americanas-001');
    await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
    await tester.pump();
    expect(
      find.descendant(of: cell(0, 0), matching: find.text('M')),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(
      find.descendant(of: cell(0, 0), matching: find.text('M')),
      findsNothing,
    );
  });

  test('formats elapsed time', () {
    expect(formatElapsed(const Duration(seconds: 7)), '0:07');
    expect(formatElapsed(const Duration(minutes: 12, seconds: 5)), '12:05');
    expect(
      formatElapsed(const Duration(hours: 1, minutes: 2, seconds: 3)),
      '1:02:03',
    );
  });
}
