import 'dart:developer' as developer;

/// Logs [message] under the `monetization` name (DevTools and logcat).
void log(String message, {Object? error, StackTrace? stackTrace}) => developer
    .log(message, name: 'monetization', error: error, stackTrace: stackTrace);
