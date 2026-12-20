import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/catalog/presentation/home_screen.dart';
import 'package:cruzatema/features/store/presentation/store_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monetization/monetization.dart';

import '../../../support/app_harness.dart';
import '../../../support/fakes.dart';
import '../../../support/monetization_fakes.dart';

final Finder banner = find.byKey(const ValueKey('fake-banner'));
final Finder storeButton = find.byTooltip('Remover anúncios');

String? storeMessage(WidgetTester tester) => tester
    .widgetList<Text>(find.byKey(const ValueKey('store-message')))
    .firstOrNull
    ?.data;

Future<void> openStore(WidgetTester tester) async {
  await tester.tap(storeButton);
  await tester.pumpAndSettle();
  expect(find.byType(StoreScreen), findsOneWidget);
}

void main() {
  final puzzles = [fixture('americanas-3x3')];

  group('banner', () {
    testWidgets('on the home and the theme list, never on the grid', (
      tester,
    ) async {
      await pumpApp(tester, puzzles);
      expect(banner, findsOneWidget);
      await tester.tap(find.text('Teste'));
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      await tester.tap(find.text('Puzzle 1'));
      await tester.pumpAndSettle();
      expect(banner, findsNothing);
    });

    testWidgets('a buyer sees no banner and no store button', (tester) async {
      await pumpApp(
        tester,
        puzzles,
        monetization: MonetizationFakes(adsRemoved: true),
      );
      expect(banner, findsNothing);
      expect(storeButton, findsNothing);
    });
  });

  group('store screen', () {
    testWidgets('buying removes ads at once', (tester) async {
      final fakes = MonetizationFakes();
      await pumpApp(tester, puzzles, monetization: fakes);
      await openStore(tester);
      expect(
        find.text('3 dicas grátis por dia, sem assistir anúncio'),
        findsOneWidget,
      );
      await tester.tap(find.text(r'Comprar por R$ 14,90'));
      await tester.pumpAndSettle();
      expect(storeMessage(tester), 'Anúncios removidos. Obrigado pelo apoio!');
      expect(find.text('Restaurar compras'), findsNothing);
      expect(fakes.ads.enabled, isFalse);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(banner, findsNothing);
      expect(storeButton, findsNothing);
    });

    testWidgets('restore purchases is always offered', (tester) async {
      final fakes = MonetizationFakes();
      await pumpApp(tester, puzzles, monetization: fakes);
      await openStore(tester);
      await tester.tap(find.text('Restaurar compras'));
      await tester.pumpAndSettle();
      expect(storeMessage(tester), 'Nenhuma compra encontrada nesta conta.');

      fakes.store.owned = true;
      await tester.tap(find.text('Restaurar compras'));
      await tester.pumpAndSettle();
      expect(storeMessage(tester), 'Anúncios removidos. Obrigado pelo apoio!');
    });

    testWidgets('pending and failed purchases are explained', (tester) async {
      final fakes = MonetizationFakes(
        store: FakeStoreGateway(nextBuy: const PurchasePending()),
      );
      await pumpApp(tester, puzzles, monetization: fakes);
      await openStore(tester);
      await tester.tap(find.text(r'Comprar por R$ 14,90'));
      await tester.pumpAndSettle();
      expect(storeMessage(tester), startsWith('Pagamento pendente'));

      fakes.store.emit(const PurchaseFailed());
      await tester.pumpAndSettle();
      expect(storeMessage(tester), 'A compra não foi concluída.');
    });

    testWidgets('an unavailable store disables buying', (tester) async {
      await pumpApp(
        tester,
        puzzles,
        monetization: MonetizationFakes(
          store: FakeStoreGateway(priceText: null),
        ),
      );
      await openStore(tester);
      expect(storeMessage(tester), 'A loja não está disponível agora.');
      final buy = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(buy.onPressed, isNull);
    });

    testWidgets('privacy options only where consent requires them', (
      tester,
    ) async {
      final fakes = MonetizationFakes();
      await pumpApp(tester, puzzles, monetization: fakes);
      await openStore(tester);
      expect(find.text('Opções de privacidade'), findsNothing);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      fakes.consent.privacyRequired = true;
      await openStore(tester);
      await tester.tap(find.text('Opções de privacidade'));
      await tester.pumpAndSettle();
      expect(fakes.consent.privacyShown, 1);
    });
  });

  group('ads at launch', () {
    testWidgets('consent runs and the SDK starts', (tester) async {
      final fakes = MonetizationFakes();
      await pumpApp(tester, puzzles, monetization: fakes);
      expect(fakes.consent.gathered, 1);
      expect(fakes.ads.initialized, isTrue);
    });

    testWidgets('a buyer gets no consent form and no SDK', (tester) async {
      final fakes = MonetizationFakes(adsRemoved: true);
      await pumpApp(tester, puzzles, monetization: fakes);
      expect(fakes.consent.gathered, 0);
      expect(fakes.ads.initialized, isFalse);
    });
  });

  group('interstitial', () {
    Future<void> solve(WidgetTester tester) async {
      await typeOnKeyboard(tester, solveAmericanas);
      expect(find.text('Parabéns!'), findsOneWidget);
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();
    }

    testWidgets('only after leaving the second solved puzzle', (tester) async {
      final fakes = MonetizationFakes();
      final clock = FakeClock(DateTime(2026, 12, 20, 9));
      await pumpApp(tester, puzzles, monetization: fakes, clock: clock);
      clock.current = clock.current.add(const Duration(minutes: 2));

      // Theme puzzle, then the same puzzle as the daily challenge.
      await tester.tap(find.text('Teste'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Puzzle 1'));
      await tester.pumpAndSettle();
      await typeOnKeyboard(tester, 'MAR');
      expect(fakes.ads.interstitialsShown, 0);
      await typeOnKeyboard(tester, 'UVAEU');
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();
      expect(fakes.ads.interstitialsShown, 0);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jogar'));
      await tester.pumpAndSettle();
      await solve(tester);
      expect(fakes.ads.interstitialsShown, 1);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('never for a buyer', (tester) async {
      final fakes = MonetizationFakes(adsRemoved: true);
      final clock = FakeClock(DateTime(2026, 12, 20, 9));
      await pumpApp(tester, puzzles, monetization: fakes, clock: clock);
      clock.current = clock.current.add(const Duration(minutes: 2));
      await tester.tap(find.text('Teste'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Puzzle 1'));
      await tester.pumpAndSettle();
      await solve(tester);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jogar'));
      await tester.pumpAndSettle();
      await solve(tester);
      expect(fakes.ads.interstitialsShown, 0);
    });
  });

  group('hint denials explain why', () {
    for (final (reason, message) in [
      (HintDenialReason.quotaExhausted, 'Você já usou as 3 dicas grátis'),
      (HintDenialReason.adUnavailable, 'Nenhum anúncio disponível agora'),
      (HintDenialReason.adNotCompleted, 'Assista ao anúncio até o fim'),
    ]) {
      testWidgets(reason.name, (tester) async {
        final hints = FakeHintPolicy()..decision = HintDenied(reason);
        await pumpApp(tester, puzzles, hints: hints);
        await tester.tap(find.text('Jogar'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Ajuda'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Revelar letra'));
        await tester.pumpAndSettle();
        expect(find.textContaining(message), findsOneWidget);
      });
    }
  });
}
