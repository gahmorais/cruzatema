import 'package:crossword_domain/crossword_domain.dart';

/// Grants every hint.
///
/// Temporary until the ad-based and quota-based policies (phase F7).
final class UnlimitedHintPolicy implements HintPolicy {
  /// Creates the policy.
  const new();

  @override
  Future<HintDecision> requestHint(HintRequested request) async =>
      const HintGranted(HintSource.freeQuota);
}
