import 'package:cruzatema/app/monetization.dart';
import 'package:cruzatema/features/store/application/remove_ads_controller.dart';
import 'package:cruzatema/features/store/application/remove_ads_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monetization/monetization.dart';

import '../../../support/monetization_fakes.dart';

void main() {
  late MonetizationFakes fakes;
  late ProviderContainer container;

  /// Starts the controller and lets it check the store.
  Future<void> start({bool adsRemoved = false, FakeStoreGateway? store}) async {
    fakes = MonetizationFakes(adsRemoved: adsRemoved, store: store);
    container = ProviderContainer(overrides: fakes.overrides);
    addTearDown(container.dispose);
    container.listen(removeAdsControllerProvider, (_, _) {});
    await pumpEventQueue();
  }

  RemoveAdsState state() => container.read(removeAdsControllerProvider);
  RemoveAdsController controller() =>
      container.read(removeAdsControllerProvider.notifier);
  bool saved() => fakes.entitlements.owned.contains(removeAdsProductId);

  test('loads the price and starts with ads', () async {
    await start();
    expect(
      state(),
      const RemoveAdsState(owned: false, price: r'R$ 14,90', priceLoaded: true),
    );
    expect(state().canBuy, isTrue);
    expect(fakes.ads.enabled, isTrue);
    expect(fakes.store.checkCalls, 1);
  });

  test('a saved purchase turns ads off before the store answers', () async {
    fakes = MonetizationFakes(adsRemoved: true);
    container = ProviderContainer(overrides: fakes.overrides);
    addTearDown(container.dispose);
    expect(container.read(removeAdsControllerProvider).owned, isTrue);
    expect(fakes.ads.enabled, isFalse);
  });

  test('buying grants, saves and turns ads off', () async {
    await start();
    await controller().buy();
    await pumpEventQueue();
    expect(state().owned, isTrue);
    expect(state().status, RemoveAdsStatus.idle);
    expect(saved(), isTrue);
    expect(fakes.ads.enabled, isFalse);
  });

  test('a pending payment grants nothing until the store approves', () async {
    await start(store: FakeStoreGateway(nextBuy: const PurchasePending()));
    await controller().buy();
    await pumpEventQueue();
    expect(state().status, RemoveAdsStatus.pending);
    expect(state().owned, isFalse);
    expect(fakes.ads.enabled, isTrue);

    fakes.store.emit(const PurchaseGranted());
    await pumpEventQueue();
    expect(state().owned, isTrue);
    expect(saved(), isTrue);
  });

  test('a failed purchase reports it; a canceled one goes back', () async {
    await start(store: FakeStoreGateway(nextBuy: const PurchaseFailed()));
    await controller().buy();
    await pumpEventQueue();
    expect(state().status, RemoveAdsStatus.failed);

    fakes.store.nextBuy = const PurchaseCanceled();
    await controller().buy();
    await pumpEventQueue();
    expect(state().status, RemoveAdsStatus.idle);
    expect(state().owned, isFalse);
  });

  test('an unavailable store cannot be bought from', () async {
    await start(store: FakeStoreGateway(priceText: null));
    expect(state().priceLoaded, isTrue);
    expect(state().canBuy, isFalse);
    await controller().buy();
    expect(fakes.store.buyCalls, 0);
  });

  test('restore finds a purchase made on another device', () async {
    await start();
    fakes.store.owned = true;
    await controller().restore();
    expect(state().owned, isTrue);
    expect(saved(), isTrue);
    expect(fakes.store.restoreCalls, 1);
  });

  test('restore says when the account has no purchase', () async {
    await start();
    await controller().restore();
    expect(state().status, RemoveAdsStatus.notFound);
    expect(state().owned, isFalse);
  });

  test('restore with the store unreachable changes nothing', () async {
    await start();
    fakes.store.ownership = Ownership.unknown;
    await controller().restore();
    expect(state().status, RemoveAdsStatus.idle);
  });

  test('the store finds a purchase the device did not know', () async {
    await start(store: FakeStoreGateway(owned: true));
    expect(state().owned, isTrue);
    expect(saved(), isTrue);
    expect(fakes.ads.enabled, isFalse);
  });

  test('a refund brings ads back', () async {
    await start(adsRemoved: true, store: FakeStoreGateway());
    expect(state().owned, isFalse);
    expect(saved(), isFalse);
    expect(fakes.ads.enabled, isTrue);
  });

  test('an offline launch keeps the saved purchase', () async {
    final store = FakeStoreGateway(priceText: null)
      ..ownership = Ownership.unknown;
    await start(adsRemoved: true, store: store);
    expect(state().owned, isTrue);
    expect(fakes.ads.enabled, isFalse);
  });
}
