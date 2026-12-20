import 'dart:async';

import 'package:consent/consent.dart';
import 'package:cruzatema/app/app.dart';
import 'package:cruzatema/app/database.dart';
import 'package:cruzatema/app/infrastructure/ad_units.dart';
import 'package:cruzatema/app/infrastructure/database/app_database.dart';
import 'package:cruzatema/app/infrastructure/system_clock.dart';
import 'package:cruzatema/app/monetization.dart';
import 'package:cruzatema/app/ports.dart';
import 'package:cruzatema/features/play/infrastructure/asset_puzzle_repository.dart';
import 'package:cruzatema/features/play/infrastructure/drift_progress_repository.dart';
import 'package:cruzatema/features/store/application/app_hint_policy.dart';
import 'package:cruzatema/features/store/application/remove_ads_controller.dart';
import 'package:cruzatema/features/store/infrastructure/drift_monetization_stores.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monetization/monetization.dart';

/// Composition root: binds each port to its adapter.
List<Override> productionOverrides(
  AppDatabase database, {
  required bool adsRemoved,
}) {
  const clock = SystemClock();
  final platform = defaultTargetPlatform;
  final units = adUnitsForBuild(platform: platform);
  final freeHints = DriftFreeHintStore(database);
  return [
    appDatabaseProvider.overrideWithValue(database),
    clockProvider.overrideWithValue(clock),
    puzzleRepositoryProvider.overrideWithValue(
      AssetPuzzleRepository(rootBundle),
    ),
    progressRepositoryProvider.overrideWithValue(
      DriftProgressRepository(database, clock),
    ),
    adsGatewayProvider.overrideWithValue(
      units == null ? const NoAdsGateway() : AdMobAdsGateway(units),
    ),
    storeGatewayProvider.overrideWithValue(
      InAppPurchaseStoreGateway.forDevice(removeAdsProductId),
    ),
    consentServiceProvider.overrideWithValue(UmpConsentService()),
    trackingAuthorizationProvider.overrideWithValue(
      platform == TargetPlatform.iOS
          ? const AttTrackingAuthorization()
          : const NoTrackingAuthorization(),
    ),
    entitlementStoreProvider.overrideWithValue(
      DriftEntitlementStore(database, clock),
    ),
    freeHintStoreProvider.overrideWithValue(freeHints),
    initialAdsRemovedProvider.overrideWithValue(adsRemoved),
    hintPolicyProvider.overrideWith(
      (ref) => AppHintPolicy(
        adsRemoved: () => ref.read(removeAdsControllerProvider).owned,
        quota: freeHints,
        ads: () => ref.read(adsGatewayProvider),
        clock: clock,
      ),
    ),
  ];
}

/// Starts the app with the production adapters.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase.open();
  // Read before the first frame: a buyer never sees an ad flash.
  final adsRemoved = await DriftEntitlementStore(
    database,
    const SystemClock(),
  ).isOwned(removeAdsProductId);
  runApp(
    ProviderScope(
      overrides: productionOverrides(database, adsRemoved: adsRemoved),
      child: const CruzaTemaApp(),
    ),
  );
}
