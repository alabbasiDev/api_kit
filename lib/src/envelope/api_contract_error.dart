/// Thrown in strict mode when a response body does not match the declared
/// [EnvelopeSchema].
///
/// This is a programming / configuration error, not a runtime [ApiError].
final class ApiContractError extends Error {
  /// Creates a contract violation describing [reason].
  ///
  /// [endpoint] is included in [toString] only when it is non-null.
  ApiContractError({
    this.endpoint,
    required this.reason,
    this.observedKeys = const <String>[],
    this.httpStatus,
  });

  /// Endpoint or label that produced the mismatched body, when shown.
  final String? endpoint;

  /// Human-readable explanation of the mismatch.
  final String reason;

  /// Top-level keys observed on the body, when it was a map.
  final List<String> observedKeys;

  /// HTTP status associated with the response, when known.
  final int? httpStatus;

  @override
  String toString() {
    final String keys = observedKeys.isEmpty
        ? '(none)'
        : observedKeys.join(', ');
    final String status = httpStatus == null ? 'n/a' : '$httpStatus';
    final String endpointPart =
        endpoint == null ? '' : 'endpoint: $endpoint, ';
    return 'ApiContractError(${endpointPart}httpStatus: $status, '
        'reason: $reason, observedKeys: $keys)';
  }
}
