import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/app/app.dart';
import 'package:cruzatema/app/ports.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'in_memory_progress_repository.dart';
import 'monetization_fakes.dart';

/// Pumps the whole app over fakes and returns the progress store.
Future<InMemoryProgressRepository> pumpApp(
  WidgetTester tester,
  List<Puzzle> puzzles, {
  DateTime? now,
  FakeClock? clock,
  InMemoryProgressRepository? progress,
  MonetizationFakes? monetization,
  HintPolicy? hints,
}) async {
  final store = progress ?? InMemoryProgressRepository();
  final fakes = monetization ?? MonetizationFakes();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        puzzleRepositoryProvider.overrideWithValue(
          FakePuzzleRepository(puzzles),
        ),
        progressRepositoryProvider.overrideWithValue(store),
        hintPolicyProvider.overrideWithValue(hints ?? FakeHintPolicy()),
        ...fakes.overrides,
        clockProvider.overrideWithValue(
          clock ?? FakeClock(now ?? DateTime(2026, 12, 20, 9)),
        ),
      ],
      child: const CruzaTemaApp(),
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

/// Types [letters] on the on-screen keyboard.
Future<void> typeOnKeyboard(WidgetTester tester, String letters) async {
  for (final letter in letters.split('')) {
    await tester.tap(find.text(letter).last);
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// Letters that solve the americanas fixture, in typing order.
const solveAmericanas = 'MARUVAEU';

/// Taps the app bar back button. (`tester.pageBack` looks for the
/// Cupertino button, which `material_ui` apps do not use.)
Future<void> goBack(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}
