import 'package:cruzatema/app/app.dart';
import 'package:cruzatema/app/ports.dart';
import 'package:cruzatema/features/play/infrastructure/in_memory_progress_repository.dart';
import 'package:cruzatema/features/play/presentation/play_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester, FakePuzzleRepository repo) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          puzzleRepositoryProvider.overrideWithValue(repo),
          progressRepositoryProvider.overrideWithValue(
            InMemoryProgressRepository(),
          ),
          hintPolicyProvider.overrideWithValue(FakeHintPolicy()),
          clockProvider.overrideWithValue(FakeClock(DateTime(2026))),
        ],
        child: const CruzaTemaApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('home lists puzzles by theme and opens one', (tester) async {
    await pumpApp(
      tester,
      FakePuzzleRepository([
        fixture('americanas-3x3'),
        fixture('diretas-bent-arrows'),
      ]),
    );
    expect(find.text('CruzaTema'), findsOneWidget);
    expect(find.text('Teste'), findsOneWidget);
    expect(find.text('Americanas · fácil'), findsOneWidget);
    expect(find.text('Diretas · difícil'), findsOneWidget);

    await tester.tap(find.text('Puzzle 1'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayScreen), findsOneWidget);
  });

  testWidgets('home says when there is no content', (tester) async {
    await pumpApp(tester, FakePuzzleRepository([]));
    expect(find.text('Nenhum puzzle disponível ainda.'), findsOneWidget);
  });
}
