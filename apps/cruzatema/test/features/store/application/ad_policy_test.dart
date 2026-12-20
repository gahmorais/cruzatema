import 'dart:async';

import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/store/application/ad_coordinator.dart';
import 'package:cruzatema/features/store/application/ad_policy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monetization/monetization.dart';

import '../../../support/fakes.dart';

void main() {
  final start = DateTime(2026, 12, 20, 9);
  late FakeClock clock;
  late AdPolicy policy;

  void solve(int times) {
    for (var i = 0; i < times; i++) {
      policy.onPuzzleCompleted();
    }
  }

  void wait(Duration duration) => clock.current = clock.current.add(duration);

  setUp(() {
    clock = FakeClock(start);
    policy = AdPolicy(clock, sessionStart: start);
  });

  group('AdPolicy', () {
    test('banners everywhere except the play screen', () {
      expect(policy.allowsBannerOn(AdScreen.home), isTrue);
      expect(policy.allowsBannerOn(AdScreen.theme), isTrue);
      expect(policy.allowsBannerOn(AdScreen.play), isFalse);
    });

    test('no interstitial before enough solved puzzles', () {
      wait(const Duration(minutes: 10));
      expect(policy.shouldShowInterstitial, isFalse);
      solve(1);
      expect(policy.shouldShowInterstitial, isFalse);
      solve(1);
      expect(policy.shouldShowInterstitial, isTrue);
    });

    test('no interstitial in the first minute of the session', () {
      solve(5);
      wait(const Duration(seconds: 59));
      expect(policy.shouldShowInterstitial, isFalse);
      wait(const Duration(seconds: 1));
      expect(policy.shouldShowInterstitial, isTrue);
    });

    test('interstitials are spaced by the cooldown and reset the count', () {
      wait(const Duration(minutes: 2));
      solve(2);
      policy.onInterstitialShown();
      expect(policy.shouldShowInterstitial, isFalse);
      solve(2);
      wait(const Duration(minutes: 2, seconds: 59));
      expect(policy.shouldShowInterstitial, isFalse);
      wait(const Duration(seconds: 1));
      expect(policy.shouldShowInterstitial, isTrue);
    });

    test('an ad that did not show keeps the count', () {
      wait(const Duration(minutes: 2));
      solve(2);
      expect(policy.shouldShowInterstitial, isTrue);
      // Nothing recorded: the next exit tries again.
      expect(policy.shouldShowInterstitial, isTrue);
    });
  });

  group('AdCoordinator', () {
    late StreamController<DomainEvent> events;
    late FakeAdsGateway ads;
    late AdCoordinator coordinator;

    setUp(() {
      events = StreamController<DomainEvent>.broadcast();
      ads = FakeAdsGateway();
      coordinator = AdCoordinator(policy, () => ads, events.stream);
    });
    tearDown(() async {
      await coordinator.dispose();
      await events.close();
    });

    Future<void> complete(int times) async {
      for (var i = 0; i < times; i++) {
        events.add(
          const PuzzleCompleted('p', elapsed: Duration.zero, hintsUsed: 0),
        );
      }
      await pumpEventQueue();
    }

    test('counts completed puzzles, ignoring other events', () async {
      events.add(const HintRequested('p', HintKind.letter));
      await complete(1);
      wait(const Duration(minutes: 5));
      expect(await coordinator.leavingSolvedPuzzle(), isFalse);
      await complete(1);
      expect(await coordinator.leavingSolvedPuzzle(), isTrue);
      expect(ads.interstitialsShown, 1);
      expect(await coordinator.leavingSolvedPuzzle(), isFalse);
    });

    test('shows nothing while ads are disabled', () async {
      wait(const Duration(minutes: 5));
      await complete(2);
      ads.enabled = false;
      expect(await coordinator.leavingSolvedPuzzle(), isFalse);
      expect(ads.interstitialsShown, 0);
    });

    test('an interstitial that failed to show is retried later', () async {
      wait(const Duration(minutes: 5));
      await complete(2);
      ads.interstitialResult = false;
      expect(await coordinator.leavingSolvedPuzzle(), isFalse);
      ads.interstitialResult = true;
      expect(await coordinator.leavingSolvedPuzzle(), isTrue);
      expect(ads.interstitialsShown, 2);
    });
  });
}
