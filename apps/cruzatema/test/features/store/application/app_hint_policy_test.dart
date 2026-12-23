import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/store/application/app_hint_policy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monetization/monetization.dart';

import '../../../support/fakes.dart';
import '../../../support/monetization_fakes.dart';

void main() {
  const request = HintRequested('p', HintKind.letter);
  late FakeClock clock;
  late FakeAdsGateway ads;
  late InMemoryFreeHintStore quota;
  late bool adsRemoved;
  late AppHintPolicy policy;

  setUp(() {
    clock = FakeClock(DateTime(2026, 12, 20, 23, 59));
    ads = FakeAdsGateway();
    quota = InMemoryFreeHintStore();
    adsRemoved = false;
    policy = AppHintPolicy(
      adsRemoved: () => adsRemoved,
      quota: quota,
      ads: () => ads,
      clock: clock,
    );
  });

  group('without "remove ads"', () {
    test('a watched rewarded ad grants the hint', () async {
      expect(
        await policy.requestHint(request),
        const HintGranted(HintSource.rewardedAd),
      );
      expect(ads.rewardedShown, 1);
      expect(quota.used, isEmpty);
    });

    test('a skipped ad denies it', () async {
      ads.rewardedResult = false;
      expect(
        await policy.requestHint(request),
        const HintDenied(HintDenialReason.adNotCompleted),
      );
    });

    test('disabled ads deny it without showing anything', () async {
      ads.enabled = false;
      expect(
        await policy.requestHint(request),
        const HintDenied(HintDenialReason.adUnavailable),
      );
      expect(ads.rewardedShown, 0);
    });
  });

  group('with "remove ads"', () {
    setUp(() => adsRemoved = true);

    test('grants $dailyFreeHints free hints per day, then denies', () async {
      for (var i = 0; i < dailyFreeHints; i++) {
        expect(
          await policy.requestHint(request),
          const HintGranted(HintSource.freeQuota),
        );
      }
      expect(
        await policy.requestHint(request),
        const HintDenied(HintDenialReason.quotaExhausted),
      );
      expect(quota.used, {'2026-12-20': dailyFreeHints});
      expect(ads.rewardedShown, 0);
    });

    test('the quota renews on the next local day', () async {
      quota.used['2026-12-20'] = dailyFreeHints;
      clock.current = DateTime(2026, 12, 21, 0, 1);
      expect(
        await policy.requestHint(request),
        const HintGranted(HintSource.freeQuota),
      );
    });

    test('a purchase applies to the next request', () async {
      adsRemoved = false;
      await policy.requestHint(request);
      adsRemoved = true;
      expect(
        await policy.requestHint(request),
        const HintGranted(HintSource.freeQuota),
      );
      expect(ads.rewardedShown, 1);
    });
  });
}
