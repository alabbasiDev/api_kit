import 'package:flutter/foundation.dart';

import 'api_error.dart';

/// Prints [error] and its stack in debug builds.
///
/// [DecodingError] uses the stack stored on the error. Every other
/// [ApiError] uses [stackTrace], or [StackTrace.current] when omitted.
/// Release builds stay silent because [kDebugMode] is false.
void reportApiError(ApiError error, {StackTrace? stackTrace}) {
  if (!kDebugMode) {
    return;
  }
  final StackTrace trace = switch (error) {
    DecodingError(:final StackTrace stackTrace) => stackTrace,
    _ => stackTrace ?? StackTrace.current,
  };
  debugPrint(
    '[api_kit] ${error.runtimeType} '
    'code=${error.code} message=${error.message}',
  );
  debugPrint(trace.toString());
}
