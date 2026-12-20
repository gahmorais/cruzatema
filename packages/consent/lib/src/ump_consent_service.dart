import 'dart:async';

import 'package:consent/src/consent_service.dart';
import 'package:consent/src/log.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Consent through Google's User Messaging Platform (bundled with
/// `google_mobile_ads`). The audience is adult: users are not tagged as
/// under the age of consent.
final class UmpConsentService implements ConsentService {
  /// Creates the service; [information] is injectable for tests.
  new({ConsentInformation? information})
    : _information = information ?? ConsentInformation.instance;

  final ConsentInformation _information;

  @override
  Future<void> gatherConsent() async {
    final updated = Completer<bool>();
    _information.requestConsentInfoUpdate(
      ConsentRequestParameters(tagForUnderAgeOfConsent: false),
      () => updated.complete(true),
      (error) {
        log('UMP: consent update failed: ${error.message}');
        updated.complete(false);
      },
    );
    // Even if the update fails, the status saved in the last session still
    // answers `canRequestAds`.
    if (!await updated.future) return;

    final dismissed = Completer<void>();
    await ConsentForm.loadAndShowConsentFormIfRequired((error) {
      if (error != null) log('UMP: form: ${error.message}');
      dismissed.complete();
    });
    await dismissed.future;
  }

  @override
  Future<bool> canRequestAds() => _information.canRequestAds();

  @override
  Future<bool> isPrivacyOptionsRequired() async =>
      await _information.getPrivacyOptionsRequirementStatus() ==
      PrivacyOptionsRequirementStatus.required;

  @override
  Future<void> showPrivacyOptions() async {
    final dismissed = Completer<void>();
    await ConsentForm.showPrivacyOptionsForm((error) {
      if (error != null) log('UMP: privacy options: ${error.message}');
      dismissed.complete();
    });
    await dismissed.future;
  }
}
