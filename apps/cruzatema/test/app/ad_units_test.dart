import 'package:cruzatema/app/infrastructure/ad_units.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monetization/monetization.dart';

void main() {
  const android = TargetPlatform.android;
  const ios = TargetPlatform.iOS;
  const real = {
    'ADMOB_BANNER_ANDROID': 'b',
    'ADMOB_INTERSTITIAL_ANDROID': 'i',
    'ADMOB_REWARDED_ANDROID': 'r',
  };

  test('debug uses the test units of each platform', () {
    expect(
      adUnitsForBuild(platform: android, env: const {}),
      androidTestAdUnits,
    );
    expect(adUnitsForBuild(platform: ios, env: const {}), iosTestAdUnits);
  });

  test('ADS=off turns ads off in any build', () {
    expect(adUnitsForBuild(platform: android, env: {'ADS': 'off'}), isNull);
    expect(
      adUnitsForBuild(
        platform: android,
        release: true,
        env: {...real, 'ADS': 'off'},
      ),
      isNull,
    );
  });

  test('release never falls back to the test units', () {
    expect(
      adUnitsForBuild(platform: android, release: true, env: const {}),
      isNull,
    );
    expect(
      adUnitsForBuild(
        platform: android,
        release: true,
        env: {...real, 'ADMOB_REWARDED_ANDROID': ' '},
      ),
      isNull,
    );
  });

  test('release uses the units of its own platform', () {
    final units = adUnitsForBuild(platform: android, release: true, env: real);
    expect(units?.banner, 'b');
    expect(units?.interstitial, 'i');
    expect(units?.rewarded, 'r');
    expect(adUnitsForBuild(platform: ios, release: true, env: real), isNull);
  });
}
