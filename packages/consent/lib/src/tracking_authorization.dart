import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:consent/src/log.dart';

/// iOS tracking request (App Tracking Transparency). Does nothing on
/// Android.
abstract interface class TrackingAuthorization {
  /// Asks for permission if not decided yet. Never throws.
  Future<void> requestIfNeeded();
}

/// Never asks: Android, tests and builds without ads.
final class NoTrackingAuthorization implements TrackingAuthorization {
  /// Creates the authorization.
  const new();

  @override
  Future<void> requestIfNeeded() async {}
}

/// Asks through the ATT prompt (iOS).
final class AttTrackingAuthorization implements TrackingAuthorization {
  /// Creates the authorization.
  const new();

  @override
  Future<void> requestIfNeeded() async {
    try {
      // If the UMP form already showed the IDFA notice, the status is
      // decided and nothing is shown again.
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status != TrackingStatus.notDetermined) return;
      final result =
          await AppTrackingTransparency.requestTrackingAuthorization();
      log('ATT: ${result.name}');
    } on Object catch (error, stack) {
      log('ATT failed', error: error, stackTrace: stack);
    }
  }
}
