import 'package:flutter/widgets.dart';
import 'package:monetization/src/ads/ads_gateway.dart';

/// Programmable [AdsGateway] for tests: no SDK and no UI. Results are set
/// by the test and every call is counted.
final class FakeAdsGateway implements AdsGateway {
  /// Creates the fake.
  new({this.rewardedResult = true, this.interstitialResult = true});

  /// What [showRewarded] returns (`false` = ad unavailable or skipped).
  bool rewardedResult;

  /// What [showInterstitial] returns (`false` = no ad loaded).
  bool interstitialResult;

  @override
  bool enabled = true;

  /// Whether [initialize] was called.
  bool initialized = false;

  /// Calls to [showInterstitial] while enabled.
  int interstitialsShown = 0;

  /// Calls to [showRewarded] while enabled.
  int rewardedShown = 0;

  @override
  Future<void> initialize() async => initialized = true;

  @override
  Widget? bannerSlot(BuildContext context) =>
      enabled ? const SizedBox(key: ValueKey('fake-banner'), height: 50) : null;

  @override
  Future<void> preloadInterstitial() async {}

  @override
  Future<void> preloadRewarded() async {}

  @override
  Future<bool> showInterstitial() async {
    if (!enabled) return false;
    interstitialsShown++;
    return interstitialResult;
  }

  @override
  Future<bool> showRewarded() async {
    if (!enabled) return false;
    rewardedShown++;
    return rewardedResult;
  }
}
