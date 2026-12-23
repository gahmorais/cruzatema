import 'dart:async';

import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/store/application/monetization_stores.dart';
import 'package:monetization/monetization.dart';

/// Free hints per local day with "remove ads".
const dailyFreeHints = 3;

/// [HintPolicy] of the app: a rewarded ad per hint, or [freeHintsPerDay]
/// free hints per local day for players who removed ads.
final class AppHintPolicy implements HintPolicy {
  /// Creates the policy. Whether ads were removed is read on every request,
  /// so a purchase applies at once.
  new({
    required this._adsRemoved,
    required this._quota,
    required this._ads,
    required this._clock,
    this.freeHintsPerDay = dailyFreeHints,
  });

  final bool Function() _adsRemoved;
  final FreeHintStore _quota;
  final AdsGateway Function() _ads;
  final Clock _clock;

  /// Free hints per day with "remove ads".
  final int freeHintsPerDay;

  @override
  Future<HintDecision> requestHint(HintRequested request) async {
    if (_adsRemoved()) {
      final day = GetDailyPuzzle.dateKey(_clock.now());
      if (await _quota.usedOn(day) >= freeHintsPerDay) {
        return const HintDenied(HintDenialReason.quotaExhausted);
      }
      await _quota.use(day);
      return const HintGranted(HintSource.freeQuota);
    }
    final ads = _ads();
    if (!ads.enabled) return const HintDenied(HintDenialReason.adUnavailable);
    final earned = await ads.showRewarded();
    unawaited(ads.preloadRewarded());
    return earned
        ? const HintGranted(HintSource.rewardedAd)
        : const HintDenied(HintDenialReason.adNotCompleted);
  }
}
