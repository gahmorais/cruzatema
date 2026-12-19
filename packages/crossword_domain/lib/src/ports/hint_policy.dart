import 'package:crossword_domain/src/events/domain_event.dart';
import 'package:meta/meta.dart';

/// Decides whether and how a hint is granted: by a rewarded ad, or from a
/// free daily quota when ads were removed.
abstract interface class HintPolicy {
  /// Handles [request]; the hint is applied only if the result is
  /// [HintGranted].
  Future<HintDecision> requestHint(HintRequested request);
}

/// Outcome of a hint request.
@immutable
sealed class HintDecision {
  const new();
}

/// The hint may be applied.
final class HintGranted extends HintDecision {
  /// Creates a grant paid by [source].
  const new(this.source);

  /// What paid for the hint.
  final HintSource source;

  @override
  bool operator ==(Object other) =>
      other is HintGranted && other.source == source;

  @override
  int get hashCode => Object.hash(HintGranted, source);
}

/// The hint was not granted.
final class HintDenied extends HintDecision {
  /// Creates a denial for [reason].
  const new(this.reason);

  /// Why it was denied.
  final HintDenialReason reason;

  @override
  bool operator ==(Object other) =>
      other is HintDenied && other.reason == reason;

  @override
  int get hashCode => Object.hash(HintDenied, reason);
}

/// What paid for a granted hint.
enum HintSource {
  /// The player watched a rewarded ad.
  rewardedAd,

  /// Free daily quota of players who removed ads.
  freeQuota,
}

/// Why a hint was denied.
enum HintDenialReason {
  /// The free daily quota is used up.
  quotaExhausted,

  /// No rewarded ad could be loaded (offline, no fill).
  adUnavailable,

  /// The player closed the ad before earning the reward.
  adNotCompleted,
}
