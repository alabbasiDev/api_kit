import '../error/api_error.dart';

/// Explicit contract describing how response bodies are classified.
///
/// Prefer a named preset. Use [EnvelopeSchema.custom] only for exotic shapes.
final class EnvelopeSchema {
  EnvelopeSchema._({
    required this.kind,
    required this.classify,
    this.errorKey,
    this.dataKey,
    this.messageKey,
    this.codeKey,
    this.detailsKey,
    this.statusKey,
  });

  /// Builds an `error`-flag schema (Abjad / e-school family).
  ///
  /// Success when [errorKey] parses to `false`. Business failure when it
  /// parses to `true`. Missing [errorKey] is a contract violation.
  factory EnvelopeSchema.errorFlag({
    String errorKey = 'error',
    String dataKey = 'data',
    String messageKey = 'message',
    String codeKey = 'code',
    String detailsKey = 'details',
  }) {
    return EnvelopeSchema._(
      kind: EnvelopeSchemaKind.errorFlag,
      errorKey: errorKey,
      dataKey: dataKey,
      messageKey: messageKey,
      codeKey: codeKey,
      detailsKey: detailsKey,
      classify: (Object? body, int httpStatus) {
        return _classifyErrorFlag(
          body: body,
          httpStatus: httpStatus,
          errorKey: errorKey,
          dataKey: dataKey,
          messageKey: messageKey,
          codeKey: codeKey,
          detailsKey: detailsKey,
        );
      },
    );
  }

  /// Builds a boolean status / success-flag schema.
  factory EnvelopeSchema.statusFlag({
    String statusKey = 'success',
    String dataKey = 'data',
    String messageKey = 'message',
    String codeKey = 'code',
    String detailsKey = 'details',
  }) {
    return EnvelopeSchema._(
      kind: EnvelopeSchemaKind.statusFlag,
      statusKey: statusKey,
      dataKey: dataKey,
      messageKey: messageKey,
      codeKey: codeKey,
      detailsKey: detailsKey,
      classify: (Object? body, int httpStatus) {
        return _classifyStatusFlag(
          body: body,
          httpStatus: httpStatus,
          statusKey: statusKey,
          dataKey: dataKey,
          messageKey: messageKey,
          codeKey: codeKey,
          detailsKey: detailsKey,
        );
      },
    );
  }

  /// Classifies solely from HTTP status; body is the success payload as-is.
  factory EnvelopeSchema.httpOnly() {
    return EnvelopeSchema._(
      kind: EnvelopeSchemaKind.httpOnly,
      classify: _classifyHttpOnly,
    );
  }

  /// Always treats the body as a success payload, ignoring HTTP status.
  factory EnvelopeSchema.raw() {
    return EnvelopeSchema._(
      kind: EnvelopeSchemaKind.raw,
      classify: (Object? body, int httpStatus) {
        return EnvelopeClassification.success(data: body);
      },
    );
  }

  /// Escape hatch for exotic backends.
  factory EnvelopeSchema.custom({
    required EnvelopeClassifier classify,
  }) {
    return EnvelopeSchema._(
      kind: EnvelopeSchemaKind.custom,
      classify: classify,
    );
  }

  /// Which preset produced this schema.
  final EnvelopeSchemaKind kind;

  /// Classifier invoked by [EnvelopeDecoder].
  final EnvelopeClassifier classify;

  /// Key holding the boolean error flag, when applicable.
  final String? errorKey;

  /// Key holding the success payload, when applicable.
  final String? dataKey;

  /// Key holding the backend message, when applicable.
  final String? messageKey;

  /// Key holding the backend code, when applicable.
  final String? codeKey;

  /// Key holding validation / detail payload, when applicable.
  final String? detailsKey;

  /// Key holding the boolean status / success flag, when applicable.
  final String? statusKey;
}

/// Identifies which [EnvelopeSchema] preset is in use.
enum EnvelopeSchemaKind {
  /// Boolean `error` flag schema.
  errorFlag,

  /// Boolean status / success flag schema.
  statusFlag,

  /// HTTP-status-only schema.
  httpOnly,

  /// Pass-through body schema.
  raw,

  /// User-supplied classifier.
  custom,
}

/// Classifies a response body and HTTP status into an [EnvelopeClassification].
typedef EnvelopeClassifier = EnvelopeClassification Function(
  Object? body,
  int httpStatus,
);

/// Outcome of envelope classification before domain decoding.
sealed class EnvelopeClassification {
  /// Creates a classification outcome.
  const EnvelopeClassification();

  /// Successful envelope with optional extracted [data].
  factory EnvelopeClassification.success({
    Object? data,
    Map<String, Object?> extras = const <String, Object?>{},
  }) {
    return EnvelopeSuccessClassification(data: data, extras: extras);
  }

  /// Failed envelope mapped to a structured [error].
  factory EnvelopeClassification.failure(ApiError error) {
    return EnvelopeFailureClassification(error);
  }

  /// Body does not match the declared schema keys.
  factory EnvelopeClassification.mismatch({
    required String reason,
    List<String> observedKeys = const <String>[],
  }) {
    return EnvelopeMismatchClassification(
      reason: reason,
      observedKeys: observedKeys,
    );
  }
}

/// Envelope classified as success.
final class EnvelopeSuccessClassification extends EnvelopeClassification {
  /// Creates a success classification.
  const EnvelopeSuccessClassification({
    this.data,
    this.extras = const <String, Object?>{},
  });

  /// Payload extracted for domain decoding (often the `data` field).
  final Object? data;

  /// Top-level siblings retained for the host (for example `token`).
  final Map<String, Object?> extras;
}

/// Envelope classified as a structured API failure.
final class EnvelopeFailureClassification extends EnvelopeClassification {
  /// Creates a failure classification.
  const EnvelopeFailureClassification(this.error);

  /// Structured failure.
  final ApiError error;
}

/// Envelope did not match the declared contract.
final class EnvelopeMismatchClassification extends EnvelopeClassification {
  /// Creates a mismatch classification.
  const EnvelopeMismatchClassification({
    required this.reason,
    this.observedKeys = const <String>[],
  });

  /// Why the body was rejected.
  final String reason;

  /// Observed top-level keys when the body was a map.
  final List<String> observedKeys;
}

EnvelopeClassification _classifyErrorFlag({
  required Object? body,
  required int httpStatus,
  required String errorKey,
  required String dataKey,
  required String messageKey,
  required String codeKey,
  required String detailsKey,
}) {
  final EnvelopeClassification? httpFailure =
      _classifyNonSuccessHttp(httpStatus, body, messageKey, codeKey);
  if (httpFailure != null) {
    return httpFailure;
  }
  if (body is! Map) {
    return EnvelopeClassification.mismatch(
      reason: 'Expected a JSON object with "$errorKey", got ${_typeName(body)}',
    );
  }
  final Map<String, Object?> map = _asStringKeyedMap(body);
  if (!map.containsKey(errorKey)) {
    return EnvelopeClassification.mismatch(
      reason: 'Missing required key "$errorKey"',
      observedKeys: map.keys.toList(growable: false),
    );
  }
  final bool? isError = _parseBoolFlag(map[errorKey]);
  if (isError == null) {
    return EnvelopeClassification.mismatch(
      reason: 'Key "$errorKey" is not a boolean-compatible value',
      observedKeys: map.keys.toList(growable: false),
    );
  }
  final String? code = _readString(map[codeKey]);
  final String? message = _readString(map[messageKey]);
  if (isError) {
    return EnvelopeClassification.failure(
      _businessOrValidationError(
        code: code,
        message: message,
        details: map[detailsKey],
        httpStatus: httpStatus,
      ),
    );
  }
  return EnvelopeClassification.success(
    data: map[dataKey],
    extras: _extrasExcluding(
      map,
      <String>{errorKey, dataKey, messageKey, codeKey, detailsKey},
    ),
  );
}

EnvelopeClassification _classifyStatusFlag({
  required Object? body,
  required int httpStatus,
  required String statusKey,
  required String dataKey,
  required String messageKey,
  required String codeKey,
  required String detailsKey,
}) {
  final EnvelopeClassification? httpFailure =
      _classifyNonSuccessHttp(httpStatus, body, messageKey, codeKey);
  if (httpFailure != null) {
    return httpFailure;
  }
  if (body is! Map) {
    return EnvelopeClassification.mismatch(
      reason:
          'Expected a JSON object with "$statusKey", got ${_typeName(body)}',
    );
  }
  final Map<String, Object?> map = _asStringKeyedMap(body);
  if (!map.containsKey(statusKey)) {
    return EnvelopeClassification.mismatch(
      reason: 'Missing required key "$statusKey"',
      observedKeys: map.keys.toList(growable: false),
    );
  }
  final bool? isSuccess = _parseBoolFlag(map[statusKey]);
  if (isSuccess == null) {
    return EnvelopeClassification.mismatch(
      reason: 'Key "$statusKey" is not a boolean-compatible value',
      observedKeys: map.keys.toList(growable: false),
    );
  }
  final String? code = _readString(map[codeKey]);
  final String? message = _readString(map[messageKey]);
  if (!isSuccess) {
    return EnvelopeClassification.failure(
      _businessOrValidationError(
        code: code,
        message: message,
        details: map[detailsKey],
        httpStatus: httpStatus,
      ),
    );
  }
  return EnvelopeClassification.success(
    data: map[dataKey],
    extras: _extrasExcluding(
      map,
      <String>{statusKey, dataKey, messageKey, codeKey, detailsKey},
    ),
  );
}

EnvelopeClassification _classifyHttpOnly(Object? body, int httpStatus) {
  if (httpStatus >= 200 && httpStatus < 300) {
    return EnvelopeClassification.success(data: body);
  }
  if (httpStatus == 401) {
    return EnvelopeClassification.failure(
      Unauthorized(code: '401', message: _messageFromBody(body)),
    );
  }
  if (httpStatus == 422) {
    return EnvelopeClassification.failure(
      ValidationError(
        fields: _validationFieldsFromBody(body),
        code: '422',
        message: _messageFromBody(body),
      ),
    );
  }
  return EnvelopeClassification.failure(
    HttpError(
      statusCode: httpStatus,
      code: '$httpStatus',
      message: _messageFromBody(body),
    ),
  );
}

EnvelopeClassification? _classifyNonSuccessHttp(
  int httpStatus,
  Object? body,
  String messageKey,
  String codeKey,
) {
  if (httpStatus >= 200 && httpStatus < 300) {
    return null;
  }
  final String? message = body is Map
      ? _readString(_asStringKeyedMap(body)[messageKey])
      : _messageFromBody(body);
  final String? code = body is Map
      ? _readString(_asStringKeyedMap(body)[codeKey])
      : null;
  if (httpStatus == 401) {
    return EnvelopeClassification.failure(
      Unauthorized(code: code ?? '401', message: message),
    );
  }
  if (httpStatus == 422) {
    return EnvelopeClassification.failure(
      ValidationError(
        fields: _validationFieldsFromBody(body),
        code: code ?? '422',
        message: message,
      ),
    );
  }
  return EnvelopeClassification.failure(
    HttpError(
      statusCode: httpStatus,
      code: code ?? '$httpStatus',
      message: message,
    ),
  );
}

ApiError _businessOrValidationError({
  required String? code,
  required String? message,
  required Object? details,
  required int httpStatus,
}) {
  if (code == '401' || code == 'unauthorized') {
    return Unauthorized(code: code, message: message);
  }
  final Map<String, List<String>> fields = _validationFieldsFromValue(details);
  if (fields.isNotEmpty || httpStatus == 422) {
    return ValidationError(fields: fields, code: code, message: message);
  }
  return BusinessError(code: code, message: message);
}

Map<String, Object?> _extrasExcluding(
  Map<String, Object?> map,
  Set<String> excluded,
) {
  return Map<String, Object?>.fromEntries(
    map.entries.where(
      (MapEntry<String, Object?> entry) => !excluded.contains(entry.key),
    ),
  );
}

Map<String, Object?> _asStringKeyedMap(Map<dynamic, dynamic> raw) {
  return <String, Object?>{
    for (final MapEntry<dynamic, dynamic> entry in raw.entries)
      entry.key.toString(): entry.value,
  };
}

bool? _parseBoolFlag(Object? value) {
  if (value is bool) {
    return value;
  }
  if (value is num) {
    if (value == 1) {
      return true;
    }
    if (value == 0) {
      return false;
    }
    return null;
  }
  if (value is String) {
    final String normalized = value.trim().toLowerCase();
    if (normalized == 'true' || normalized == '1') {
      return true;
    }
    if (normalized == 'false' || normalized == '0') {
      return false;
    }
  }
  return null;
}

String? _readString(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is String) {
    return value;
  }
  return value.toString();
}

String? _messageFromBody(Object? body) {
  if (body is Map) {
    final Map<String, Object?> map = _asStringKeyedMap(body);
    return _readString(map['message']);
  }
  if (body is String) {
    return body;
  }
  return null;
}

Map<String, List<String>> _validationFieldsFromBody(Object? body) {
  if (body is! Map) {
    return const <String, List<String>>{};
  }
  final Map<String, Object?> map = _asStringKeyedMap(body);
  final Object? details = map['details'] ?? map['errors'] ?? map['fields'];
  return _validationFieldsFromValue(details);
}

Map<String, List<String>> _validationFieldsFromValue(Object? details) {
  if (details is! Map) {
    return const <String, List<String>>{};
  }
  final Map<String, Object?> map = _asStringKeyedMap(details);
  final Map<String, List<String>> fields = <String, List<String>>{};
  for (final MapEntry<String, Object?> entry in map.entries) {
    final Object? value = entry.value;
    if (value is List) {
      fields[entry.key] = value.map((Object? item) => item.toString()).toList();
      continue;
    }
    if (value != null) {
      fields[entry.key] = <String>[value.toString()];
    }
  }
  return fields;
}

String _typeName(Object? value) {
  if (value == null) {
    return 'null';
  }
  return value.runtimeType.toString();
}
