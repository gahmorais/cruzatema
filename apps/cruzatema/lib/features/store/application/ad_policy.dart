import 'package:crossword_domain/crossword_domain.dart';

/// Screens where a banner could appear.
enum AdScreen {
  /// Home (daily challenge and themes).
  home,

  /// A theme's puzzle list.
  theme,

  /// The grid. Never a banner here.
  play,
}

/// When each ad may appear. Pure Dart: knows nothing about the SDK or
/// widgets, only counts events and reads the clock.
///
/// - Banners only outside the play screen.
/// - Interstitials only when leaving a solved puzzle (so never in the
///   middle of one), every [interstitialEvery] solved puzzles, never in
///   the first [minimumSession] of the session, and at least
///   [interstitialCooldown] apart.
final class AdPolicy {
  /// Creates the policy for a session started at [sessionStart].
  new(
    this._clock, {
    required this.sessionStart,
    this.interstitialEvery = 2,
    this.minimumSession = const Duration(minutes: 1),
    this.interstitialCooldown = const Duration(minutes: 3),
  });

  final Clock _clock;

  /// When the app session started.
  final DateTime sessionStart;

  /// Solved puzzles between interstitials.
  final int interstitialEvery;

  /// No interstitial before this much session time.
  final Duration minimumSession;

  /// Minimum time between interstitials.
  final Duration interstitialCooldown;

  int _solvedSinceInterstitial = 0;
  DateTime? _lastInterstitialAt;

  /// Whether a banner may appear on [screen].
  bool allowsBannerOn(AdScreen screen) => screen != AdScreen.play;

  /// A puzzle was solved.
  void onPuzzleCompleted() => _solvedSinceInterstitial++;

  /// Asked when leaving a solved puzzle.
  bool get shouldShowInterstitial {
    final now = _clock.now();
    final last = _lastInterstitialAt;
    return _solvedSinceInterstitial >= interstitialEvery &&
        now.difference(sessionStart) >= minimumSession &&
        (last == null || now.difference(last) >= interstitialCooldown);
  }

  /// Only after the ad really appeared; if none was loaded, the count stays
  /// and the next exit tries again.
  void onInterstitialShown() {
    _solvedSinceInterstitial = 0;
    _lastInterstitialAt = _clock.now();
  }
}
