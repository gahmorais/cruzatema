import 'package:consent/consent.dart';
import 'package:cruzatema/app/monetization.dart';
import 'package:cruzatema/features/store/application/remove_ads_controller.dart';
import 'package:monetization/monetization.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ads_startup.g.dart';

/// Order required for ads: consent (UMP) → tracking (ATT, iOS) → only then
/// the ads SDK. Runs after the first frame (the forms need a screen) and
/// never holds the UI: without consent the app goes on without ads. With
/// ads disabled ("remove ads", or a build without ad ids) nothing runs: no
/// consent form, no tracking prompt, no SDK.
Future<void> startAds({
  required ConsentService consent,
  required TrackingAuthorization tracking,
  required AdsGateway ads,
}) async {
  if (!ads.enabled) return;
  await consent.gatherConsent();
  await tracking.requestIfNeeded();
  if (!await consent.canRequestAds()) return;
  // "Remove ads" may have been bought while the form was open.
  if (ads.enabled) await ads.initialize();
}

/// Runs [startAds] once per launch.
@Riverpod(keepAlive: true)
Future<void> adsStartup(Ref ref) {
  // Reads the purchase first, so a buyer's ads are already off.
  ref.read(removeAdsControllerProvider);
  return startAds(
    consent: ref.read(consentServiceProvider),
    tracking: ref.read(trackingAuthorizationProvider),
    ads: ref.read(adsGatewayProvider),
  );
}
