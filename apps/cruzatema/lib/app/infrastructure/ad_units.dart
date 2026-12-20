import 'package:flutter/foundation.dart';
import 'package:monetization/monetization.dart';

/// Ad units for this build:
/// - debug and profile: Google's test units, unless `ADS=off`;
/// - release: only the units passed with `--dart-define`
///   (`ADMOB_BANNER_ANDROID`, `ADMOB_INTERSTITIAL_ANDROID`,
///   `ADMOB_REWARDED_ANDROID` and the `_IOS` ones). If any is missing, ads
///   stay off: test units are never used in release.
AdUnitIds? adUnitsForBuild({
  required TargetPlatform platform,
  bool release = kReleaseMode,
  Map<String, String> env = _compiled,
}) {
  if (env['ADS'] == 'off') return null;
  final suffix = platform == TargetPlatform.iOS ? 'IOS' : 'ANDROID';
  String? read(String name) {
    final value = env['ADMOB_${name}_$suffix']?.trim() ?? '';
    return value.isEmpty ? null : value;
  }

  final banner = read('BANNER');
  final interstitial = read('INTERSTITIAL');
  final rewarded = read('REWARDED');
  if (banner != null && interstitial != null && rewarded != null) {
    return AdUnitIds(
      banner: banner,
      interstitial: interstitial,
      rewarded: rewarded,
    );
  }
  if (release) return null;
  return platform == TargetPlatform.iOS ? iosTestAdUnits : androidTestAdUnits;
}

const _compiled = {
  'ADS': String.fromEnvironment('ADS'),
  'ADMOB_BANNER_ANDROID': String.fromEnvironment('ADMOB_BANNER_ANDROID'),
  'ADMOB_INTERSTITIAL_ANDROID': String.fromEnvironment(
    'ADMOB_INTERSTITIAL_ANDROID',
  ),
  'ADMOB_REWARDED_ANDROID': String.fromEnvironment('ADMOB_REWARDED_ANDROID'),
  'ADMOB_BANNER_IOS': String.fromEnvironment('ADMOB_BANNER_IOS'),
  'ADMOB_INTERSTITIAL_IOS': String.fromEnvironment('ADMOB_INTERSTITIAL_IOS'),
  'ADMOB_REWARDED_IOS': String.fromEnvironment('ADMOB_REWARDED_IOS'),
};
