import 'package:consent/consent.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:mocktail/mocktail.dart';

class _MockConsentInformation extends Mock implements ConsentInformation;

class _FakeParams extends Fake implements ConsentRequestParameters;

void main() {
  late _MockConsentInformation info;
  late UmpConsentService service;

  setUpAll(() => registerFallbackValue(_FakeParams()));

  setUp(() {
    info = _MockConsentInformation();
    service = UmpConsentService(information: info);
  });

  test('requests an update without tagging users as minors', () async {
    when(() => info.requestConsentInfoUpdate(any(), any(), any()))
        .thenAnswer((call) {
          final onFailure =
              call.positionalArguments[2] as OnConsentInfoUpdateFailureListener;
          onFailure(FormError(errorCode: 1, message: 'offline'));
        });

    await service.gatherConsent();

    final params =
        verify(() => info.requestConsentInfoUpdate(captureAny(), any(), any()))
                .captured
                .single
            as ConsentRequestParameters;
    expect(params.tagForUnderAgeOfConsent, isFalse);
  });

  test('a failed update neither blocks nor throws', () async {
    when(() => info.requestConsentInfoUpdate(any(), any(), any()))
        .thenAnswer((call) {
          (call.positionalArguments[2] as OnConsentInfoUpdateFailureListener)(
            FormError(errorCode: 2, message: 'erro'),
          );
        });

    await expectLater(service.gatherConsent(), completes);
  });

  test('canRequestAds comes from UMP', () async {
    when(() => info.canRequestAds()).thenAnswer((_) async => false);
    expect(await service.canRequestAds(), isFalse);
  });

  test('privacy options only when UMP requires them', () async {
    when(() => info.getPrivacyOptionsRequirementStatus())
        .thenAnswer((_) async => PrivacyOptionsRequirementStatus.required);
    expect(await service.isPrivacyOptionsRequired(), isTrue);

    when(() => info.getPrivacyOptionsRequirementStatus())
        .thenAnswer((_) async => PrivacyOptionsRequirementStatus.notRequired);
    expect(await service.isPrivacyOptionsRequired(), isFalse);
  });
}
