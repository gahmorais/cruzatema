/// Ad consent port (UMP: LGPD/GDPR).
abstract interface class ConsentService {
  /// Refreshes the status and shows the form if the region requires it.
  /// Never throws: failures are logged and the flow continues.
  Future<void> gatherConsent();

  /// Whether ads may be requested (consent obtained or not required).
  Future<bool> canRequestAds();

  /// Whether settings must offer "privacy options".
  Future<bool> isPrivacyOptionsRequired();

  /// Reopens the privacy form.
  Future<void> showPrivacyOptions();
}

/// No form: for tests and builds without ads.
final class NoConsentService implements ConsentService {
  /// Creates the service.
  const new();

  @override
  Future<void> gatherConsent() async {}

  @override
  Future<bool> canRequestAds() async => true;

  @override
  Future<bool> isPrivacyOptionsRequired() async => false;

  @override
  Future<void> showPrivacyOptions() async {}
}
