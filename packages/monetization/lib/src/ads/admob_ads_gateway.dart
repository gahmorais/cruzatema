import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:monetization/src/ads/ad_unit_ids.dart';
import 'package:monetization/src/ads/ads_gateway.dart';
import 'package:monetization/src/log.dart';

/// [AdsGateway] backed by `google_mobile_ads`.
///
/// Nothing is requested from the SDK before [initialize], which the app
/// calls only after consent (UMP/ATT). Until then the banner stays empty
/// and `show*` returns `false`.
final class AdMobAdsGateway implements AdsGateway {
  /// Creates the gateway with the platform's ad [_units].
  new(this._units);

  final AdUnitIds _units;
  final Completer<void> _ready = Completer<void>();

  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;
  bool _loadingInterstitial = false;
  bool _loadingRewarded = false;

  @override
  bool enabled = true;

  bool get _isReady => _ready.isCompleted;

  @override
  Future<void> initialize() async {
    if (_isReady) return;
    try {
      final status = await MobileAds.instance.initialize();
      log('AdMob ready: ${status.adapterStatuses.length} adapters');
      _ready.complete();
      unawaited(preloadInterstitial());
      unawaited(preloadRewarded());
    } on Object catch (error, stack) {
      // Without the SDK the app goes on without ads.
      log('AdMob failed to start', error: error, stackTrace: stack);
    }
  }

  @override
  Widget? bannerSlot(BuildContext context) {
    if (!enabled) return null;
    return _AdMobBanner(adUnitId: _units.banner, ready: _ready.future);
  }

  @override
  Future<void> preloadInterstitial() async {
    if (!_isReady || !enabled) return;
    if (_interstitial != null || _loadingInterstitial) return;
    _loadingInterstitial = true;
    await InterstitialAd.load(
      adUnitId: _units.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          _interstitial = ad;
        },
        onAdFailedToLoad: (error) {
          _loadingInterstitial = false;
          log('Interstitial not loaded: ${error.message}');
        },
      ),
    );
  }

  @override
  Future<void> preloadRewarded() async {
    if (!_isReady || !enabled) return;
    if (_rewarded != null || _loadingRewarded) return;
    _loadingRewarded = true;
    await RewardedAd.load(
      adUnitId: _units.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingRewarded = false;
          _rewarded = ad;
        },
        onAdFailedToLoad: (error) {
          _loadingRewarded = false;
          log('Rewarded not loaded: ${error.message}');
        },
      ),
    );
  }

  @override
  Future<bool> showInterstitial() {
    final ad = _interstitial;
    if (!enabled || ad == null) return Future.syncValue(false);
    _interstitial = null;
    final result = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        unawaited(ad.dispose());
        result.complete(true);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        log('Interstitial not shown: ${error.message}');
        unawaited(ad.dispose());
        result.complete(false);
      },
    );
    unawaited(ad.show());
    return result.future;
  }

  @override
  Future<bool> showRewarded() {
    final ad = _rewarded;
    if (!enabled || ad == null) return Future.syncValue(false);
    _rewarded = null;
    var earned = false;
    final result = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      // The reward arrives before closing; answer only on close, so the
      // app does not resume under the ad.
      onAdDismissedFullScreenContent: (ad) {
        unawaited(ad.dispose());
        result.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        log('Rewarded not shown: ${error.message}');
        unawaited(ad.dispose());
        result.complete(false);
      },
    );
    unawaited(ad.show(onUserEarnedReward: (_, _) => earned = true));
    return result.future;
  }
}

/// Anchored adaptive banner, as wide as its slot. Takes no space until
/// loaded.
class _AdMobBanner extends StatefulWidget {
  const new({required this.adUnitId, required this.ready});

  final String adUnitId;
  final Future<void> ready;

  @override
  State<_AdMobBanner> createState() => _AdMobBannerState();
}

class _AdMobBannerState extends State<_AdMobBanner> {
  BannerAd? _banner;
  bool _loaded = false;
  int? _requestedWidth;

  Future<void> _load(int width) async {
    await widget.ready;
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (!mounted || size == null || width != _requestedWidth) return;
    await _banner?.dispose();
    setState(() => _loaded = false);
    final banner = BannerAd(
      adUnitId: widget.adUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          log('Banner not loaded: ${error.message}');
          unawaited(ad.dispose());
          if (mounted) setState(() => _banner = null);
        },
      ),
    );
    _banner = banner;
    await banner.load();
  }

  @override
  void dispose() {
    unawaited(_banner?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Width of the slot the app gave the banner.
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.truncate();
        if (width > 0 && width != _requestedWidth) {
          _requestedWidth = width;
          unawaited(_load(width));
        }
        final banner = _banner;
        if (banner == null || !_loaded) return const SizedBox.shrink();
        // heightFactor: as tall as the ad, even in a slot with unbounded
        // height such as Scaffold.bottomNavigationBar.
        return Center(
          heightFactor: 1,
          child: SizedBox(
            width: banner.size.width.toDouble(),
            height: banner.size.height.toDouble(),
            child: AdWidget(ad: banner),
          ),
        );
      },
    );
  }
}
