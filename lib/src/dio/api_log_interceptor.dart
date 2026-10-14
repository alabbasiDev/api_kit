import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Dio [LogInterceptor] with the same flags as the e-school / Tagadod
/// `BaseApi` logger.
///
/// Add it to your [Dio] instance. It is silent when [enabled] is false
/// (defaults to [kDebugMode]). This package does not redact bodies; keep
/// it off in release or wrap [logPrint] if you log secrets.
final class ApiLogInterceptor extends LogInterceptor {
  /// Creates a debug logger for Dio traffic.
  ApiLogInterceptor({
    bool enabled = kDebugMode,
    String loggerName = 'api_kit',
  }) : super(
          request: enabled,
          requestHeader: enabled,
          requestBody: enabled,
          responseHeader: enabled,
          responseBody: enabled,
          error: enabled,
          logPrint: (Object object) {
            if (!enabled) {
              return;
            }
            developer.log(object.toString(), name: loggerName);
          },
        );
}
