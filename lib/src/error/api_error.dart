/// Sealed taxonomy of transport and contract failures.
///
/// [code] and [message] are backend values. Consuming apps map [code] to
/// localization keys; this package never produces user-facing strings.
sealed class ApiError {
  /// Creates an API error carrying optional backend [code] and [message].
  const ApiError({this.code, this.message});

  /// Backend error code (for example `"101"` or `"401"`).
  final String? code;

  /// Backend message text, never localized by this package.
  final String? message;

  @override
  String toString() {
    final String summary = '$runtimeType code=$code message=$message';
    return switch (this) {
      DecodingError(:final StackTrace stackTrace) => '$summary\n$stackTrace',
      _ => summary,
    };
  }
}

/// No usable network path was available before the request was sent.
final class NetworkUnavailable extends ApiError {
  /// Creates a network-unavailable error.
  const NetworkUnavailable({super.code, super.message});
}

/// The request exceeded its configured timeout.
final class RequestTimeout extends ApiError {
  /// Creates a request-timeout error.
  const RequestTimeout({super.code, super.message});
}

/// A non-success HTTP status that is not modeled by a more specific type.
final class HttpError extends ApiError {
  /// Creates an HTTP error for [statusCode].
  const HttpError({required this.statusCode, super.code, super.message});

  /// HTTP status returned by the server.
  final int statusCode;
}

/// Business failure delivered under a success HTTP status (for example
/// HTTP 200 with `error: true`).
final class BusinessError extends ApiError {
  /// Creates a business-rule failure.
  const BusinessError({super.code, super.message});
}

/// Authentication or authorization failure (HTTP 401 or equivalent code).
final class Unauthorized extends ApiError {
  /// Creates an unauthorized error.
  const Unauthorized({super.code, super.message});
}

/// Field-level validation failure, typically HTTP 422.
final class ValidationError extends ApiError {
  /// Creates a validation error with per-field messages.
  const ValidationError({required this.fields, super.code, super.message});

  /// Map of field name to one or more validation messages.
  final Map<String, List<String>> fields;
}

/// Payload could not be decoded into the requested domain type.
final class DecodingError extends ApiError {
  /// Creates a decoding error with the originating [stackTrace].
  const DecodingError({required this.stackTrace, super.code, super.message});

  /// Stack trace captured when decoding failed.
  final StackTrace stackTrace;
}

/// The request was cancelled before a response was received.
final class RequestCancelled extends ApiError {
  /// Creates a cancellation error.
  const RequestCancelled({super.code, super.message});
}

/// TLS handshake or certificate validation failed.
final class TlsError extends ApiError {
  /// Creates a TLS error.
  const TlsError({super.code, super.message});
}
