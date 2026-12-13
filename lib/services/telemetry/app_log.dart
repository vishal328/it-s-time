import 'package:flutter/foundation.dart';
import 'package:its_time/services/telemetry/telemetry.dart';

/// App logging: the console in debug, Crashlytics breadcrumbs (attached
/// to the next crash) in release, and handled errors as non-fatal reports.
///
/// Keep messages free of personal data: say what failed, not whose.
abstract final class AppLog {
  /// Something worth knowing when a crash is investigated.
  static void info(String message) {
    debugPrint(message);
    Telemetry.breadcrumb(message);
  }

  /// Something went wrong but was handled and the user can carry on.
  /// Reported to Crashlytics as non-fatal, grouped by [where].
  static void error(String where, Object error, [StackTrace? stack]) {
    debugPrint('$where: $error');
    Telemetry.nonFatal(error, stack, reason: where);
  }
}
