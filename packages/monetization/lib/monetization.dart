/// Ads and in-app purchase ports with AdMob and in_app_purchase
/// adapters. App-agnostic.
///
/// Must not depend on anything specific to CruzaTema: this package may be
/// extracted to a repository shared with Retro 99.
library;

export 'src/ads/ad_unit_ids.dart';
export 'src/ads/admob_ads_gateway.dart';
export 'src/ads/ads_gateway.dart';
export 'src/ads/fake_ads_gateway.dart';
export 'src/ads/no_ads_gateway.dart';
export 'src/store/fake_store_gateway.dart';
export 'src/store/in_app_purchase_store_gateway.dart';
export 'src/store/store_gateway.dart';
