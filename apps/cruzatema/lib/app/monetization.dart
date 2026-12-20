import 'package:consent/consent.dart';
import 'package:cruzatema/features/store/application/monetization_stores.dart';
import 'package:monetization/monetization.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'monetization.g.dart';

// Ads, store and consent services. Declared unimplemented and overridden
// in `bootstrap/` (and with fakes in tests), like the domain ports.

/// Product id of "remove ads" in both stores. Cannot change once created.
const removeAdsProductId = 'remove_ads';

/// Ads SDK.
@Riverpod(keepAlive: true)
AdsGateway adsGateway(Ref ref) => throw UnimplementedError();

/// Store for [removeAdsProductId].
@Riverpod(keepAlive: true)
StoreGateway storeGateway(Ref ref) => throw UnimplementedError();

/// Ad consent (UMP).
@Riverpod(keepAlive: true)
ConsentService consentService(Ref ref) => throw UnimplementedError();

/// iOS tracking authorization.
@Riverpod(keepAlive: true)
TrackingAuthorization trackingAuthorization(Ref ref) =>
    throw UnimplementedError();

/// Locally saved purchases.
@Riverpod(keepAlive: true)
EntitlementStore entitlementStore(Ref ref) => throw UnimplementedError();

/// Free hints used per day.
@Riverpod(keepAlive: true)
FreeHintStore freeHintStore(Ref ref) => throw UnimplementedError();

/// Whether "remove ads" was owned at launch, read before the first frame
/// so a buyer never sees an ad while the store is checked.
@Riverpod(keepAlive: true)
bool initialAdsRemoved(Ref ref) => throw UnimplementedError();
