import 'package:flutter/widgets.dart';
import 'package:monetization/src/ads/ads_gateway.dart';

/// [AdsGateway] that never shows anything: release builds without ad unit
/// ids, or ads switched off on purpose.
final class NoAdsGateway implements AdsGateway {
  /// Creates the gateway.
  const new();

  @override
  bool get enabled => false;

  @override
  set enabled(bool value) {}

  @override
  Future<void> initialize() async {}

  @override
  Widget? bannerSlot(BuildContext context) => null;

  @override
  Future<void> preloadInterstitial() async {}

  @override
  Future<bool> showInterstitial() async => false;

  @override
  Future<void> preloadRewarded() async {}

  @override
  Future<bool> showRewarded() async => false;
}
