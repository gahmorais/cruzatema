import 'package:flutter/widgets.dart';

/// Ads port. The UI only knows this interface; the SDK stays in the
/// adapter (`AdMobAdsGateway`) and tests use `FakeAdsGateway`.
///
/// Nothing may block the UI: with no ad loaded, `show*` returns `false` at
/// once and the flow goes on.
abstract interface class AdsGateway {
  /// Starts the SDK. Call only after consent allows requesting ads.
  Future<void> initialize();

  /// Anchored banner, or `null` when there is none (disabled or not ready).
  Widget? bannerSlot(BuildContext context);

  /// Loads an interstitial ahead of time.
  Future<void> preloadInterstitial();

  /// Shows a loaded interstitial; `true` if it was shown.
  Future<bool> showInterstitial();

  /// Loads a rewarded ad ahead of time.
  Future<void> preloadRewarded();

  /// Shows a loaded rewarded ad; `true` only if the SDK confirmed the
  /// reward.
  Future<bool> showRewarded();

  /// Turns ads off and on at run time (for example, after "remove ads").
  bool get enabled;
  set enabled(bool value);
}
