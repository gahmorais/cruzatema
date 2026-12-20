import 'package:consent/consent.dart';
import 'package:cruzatema/app/monetization.dart';
import 'package:cruzatema/features/store/application/monetization_stores.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:monetization/monetization.dart';

/// Keeps purchases in memory.
final class InMemoryEntitlementStore implements EntitlementStore {
  /// Products recorded as owned.
  final owned = <String>{};

  @override
  Future<bool> isOwned(String productId) async => owned.contains(productId);

  @override
  Future<void> setOwned(String productId, {required bool owned}) async =>
      owned ? this.owned.add(productId) : this.owned.remove(productId);
}

/// Keeps free hint counts in memory.
final class InMemoryFreeHintStore implements FreeHintStore {
  /// Hints used per day.
  final used = <String, int>{};

  @override
  Future<int> usedOn(String day) async => used[day] ?? 0;

  @override
  Future<void> use(String day) async => used[day] = (used[day] ?? 0) + 1;
}

/// Consent whose answers the test sets, counting calls.
final class FakeConsentService implements ConsentService {
  /// Whether ads may be requested.
  bool canRequest = true;

  /// Whether the privacy options entry is required.
  bool privacyRequired = false;

  /// Calls to [gatherConsent].
  int gathered = 0;

  /// Calls to [showPrivacyOptions].
  int privacyShown = 0;

  @override
  Future<void> gatherConsent() async => gathered++;

  @override
  Future<bool> canRequestAds() async => canRequest;

  @override
  Future<bool> isPrivacyOptionsRequired() async => privacyRequired;

  @override
  Future<void> showPrivacyOptions() async => privacyShown++;
}

/// Fakes of every ads, store and consent service the app needs.
final class MonetizationFakes {
  /// Creates the fakes; [adsRemoved] is the purchase saved at launch.
  new({this.adsRemoved = false, FakeStoreGateway? store})
    : store = store ?? FakeStoreGateway(owned: adsRemoved) {
    if (adsRemoved) entitlements.owned.add(removeAdsProductId);
  }

  /// Purchase saved on the device at launch.
  final bool adsRemoved;

  /// Ads SDK.
  final ads = FakeAdsGateway();

  /// Store.
  final FakeStoreGateway store;

  /// Consent.
  final consent = FakeConsentService();

  /// Saved purchases.
  final entitlements = InMemoryEntitlementStore();

  /// Free hints.
  final freeHints = InMemoryFreeHintStore();

  /// Overrides of the monetization providers.
  List<Override> get overrides => [
    adsGatewayProvider.overrideWithValue(ads),
    storeGatewayProvider.overrideWithValue(store),
    consentServiceProvider.overrideWithValue(consent),
    trackingAuthorizationProvider.overrideWithValue(
      const NoTrackingAuthorization(),
    ),
    entitlementStoreProvider.overrideWithValue(entitlements),
    freeHintStoreProvider.overrideWithValue(freeHints),
    initialAdsRemovedProvider.overrideWithValue(adsRemoved),
  ];
}
