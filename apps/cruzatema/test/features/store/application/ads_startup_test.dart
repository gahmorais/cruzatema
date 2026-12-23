import 'package:consent/consent.dart';
import 'package:cruzatema/features/store/application/ads_startup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monetization/monetization.dart';

import '../../../support/monetization_fakes.dart';

/// Records when tracking was asked, relative to consent.
final class _RecordingTracking implements TrackingAuthorization {
  new(this._consent);

  final FakeConsentService _consent;
  int? consentCallsWhenAsked;

  @override
  Future<void> requestIfNeeded() async =>
      consentCallsWhenAsked = _consent.gathered;
}

void main() {
  late FakeConsentService consent;
  late _RecordingTracking tracking;
  late FakeAdsGateway ads;

  setUp(() {
    consent = FakeConsentService();
    tracking = _RecordingTracking(consent);
    ads = FakeAdsGateway();
  });

  Future<void> start() =>
      startAds(consent: consent, tracking: tracking, ads: ads);

  test('consent, then tracking, then the ads SDK', () async {
    await start();
    expect(consent.gathered, 1);
    expect(tracking.consentCallsWhenAsked, 1);
    expect(ads.initialized, isTrue);
  });

  test('without consent the SDK does not start', () async {
    consent.canRequest = false;
    await start();
    expect(ads.initialized, isFalse);
  });

  test('with ads disabled ("remove ads") nothing is asked', () async {
    ads.enabled = false;
    await start();
    expect(consent.gathered, 0);
    expect(tracking.consentCallsWhenAsked, isNull);
    expect(ads.initialized, isFalse);
  });
}
