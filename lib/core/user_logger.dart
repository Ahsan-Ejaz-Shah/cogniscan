import 'package:flutter/foundation.dart';

/// Debug-only style logs for AI / model responses (visible in DevTools / `flutter run`).
class UserLogger {
  UserLogger._();

  static void modelResponse(String context, Object? payload) {
    debugPrint('[UserLogger:model] $context => $payload');
  }

  static void modelError(String context, Object? error, [StackTrace? st]) {
    debugPrint('[UserLogger:model:error] $context => $error');
    if (st != null) {
      debugPrint('$st');
    }
  }
}
