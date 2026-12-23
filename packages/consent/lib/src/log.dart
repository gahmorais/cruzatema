import 'dart:developer' as developer;

/// Logs [message] under the `consent` name (visible in DevTools and logcat).
void log(String message, {Object? error, StackTrace? stackTrace}) => developer
    .log(message, name: 'consent', error: error, stackTrace: stackTrace);
