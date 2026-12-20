import 'package:meta/meta.dart';

/// Ad unit ids of one platform.
@immutable
final class AdUnitIds {
  /// Creates the ids.
  const new({
    required this.banner,
    required this.interstitial,
    required this.rewarded,
  });

  /// Anchored adaptive banner.
  final String banner;

  /// Interstitial.
  final String interstitial;

  /// Rewarded.
  final String rewarded;

  @override
  bool operator ==(Object other) =>
      other is AdUnitIds &&
      banner == other.banner &&
      interstitial == other.interstitial &&
      rewarded == other.rewarded;

  @override
  int get hashCode => Object.hash(banner, interstitial, rewarded);
}

/// Google's official Android test units
/// (developers.google.com/admob/android/test-ads). Never in production.
const androidTestAdUnits = AdUnitIds(
  banner: 'ca-app-pub-3940256099942544/9214589741',
  interstitial: 'ca-app-pub-3940256099942544/1033173712',
  rewarded: 'ca-app-pub-3940256099942544/5224354917',
);

/// Google's official iOS test units
/// (developers.google.com/admob/ios/test-ads). Never in production.
const iosTestAdUnits = AdUnitIds(
  banner: 'ca-app-pub-3940256099942544/2435281174',
  interstitial: 'ca-app-pub-3940256099942544/4411468910',
  rewarded: 'ca-app-pub-3940256099942544/1712485313',
);
