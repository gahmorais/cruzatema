import 'dart:async';

import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/app/domain_events.dart';
import 'package:cruzatema/app/monetization.dart';
import 'package:cruzatema/app/ports.dart';
import 'package:cruzatema/features/store/application/ad_policy.dart';
import 'package:monetization/monetization.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ad_coordinator.g.dart';

/// Applies the [AdPolicy] to the domain events and to the moments the UI
/// reports. The UI never calls the ads SDK itself.
final class AdCoordinator {
  /// Creates the coordinator; it counts solved puzzles from [events].
  new(this.policy, this._ads, Stream<DomainEvent> events) {
    _subscription = events.listen((event) {
      if (event is PuzzleCompleted) policy.onPuzzleCompleted();
    });
  }

  /// Rules applied.
  final AdPolicy policy;
  final AdsGateway Function() _ads;
  late final StreamSubscription<DomainEvent> _subscription;

  /// Called when the player leaves a solved puzzle: shows an interstitial
  /// if the policy allows. Returns whether one was shown.
  Future<bool> leavingSolvedPuzzle() async {
    final ads = _ads();
    if (!ads.enabled || !policy.shouldShowInterstitial) return false;
    final shown = await ads.showInterstitial();
    if (shown) policy.onInterstitialShown();
    unawaited(ads.preloadInterstitial());
    return shown;
  }

  /// Stops listening.
  Future<void> dispose() => _subscription.cancel();
}

/// The app-wide coordinator, alive from launch so it counts every solved
/// puzzle.
@Riverpod(keepAlive: true)
AdCoordinator adCoordinator(Ref ref) {
  final clock = ref.watch(clockProvider);
  final coordinator = AdCoordinator(
    AdPolicy(clock, sessionStart: clock.now()),
    () => ref.read(adsGatewayProvider),
    ref.watch(domainEventBusProvider).events,
  );
  ref.onDispose(coordinator.dispose);
  return coordinator;
}
