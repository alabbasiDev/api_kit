import '../error/api_error.dart';

/// Explicit contract describing how response bodies are classified.
///
/// Prefer a named preset. Use [EnvelopeSchema.custom] only for exotic shapes.
final class EnvelopeSchema {
  EnvelopeSchema._({
    required this.kind,
    required this.classify,
    this.errorPath,
    this.statusPath,
    this.dataPath,
    this.messagePath,
    this.codePath,
    this.detailsPath,
    this.successValues = const <Object>[],
    this.failureValues = const <Object>[],
  });

  /// Builds an `error`-flag schema.
  ///
  /// Success when the value at [errorPath] parses to `false`. Failure when it
  /// parses to `true`. Accepted values are `true` / `false`, `1` / `0`
  /// (including `1.0` / `0.0`), and the strings `true`, `false`, `1`, and
  /// `0`. `true` and `1` mean failure. A path is a list of keys. One segment
  /// is a top-level key.
  ///
  /// Missing [errorPath] is a contract violation. A missing [dataPath] is
  /// success with null data.
  factory EnvelopeSchema.errorFlag({
    List<String> errorPath = _errorPathDefault,
    List<String> dataPath = _dataPathDefault,
    List<String> messagePath = _messagePathDefault,
    List<String> codePath = _codePathDefault,
    List<String> detailsPath = _detailsPathDefault,
  }) {
    return EnvelopeSchema._(
      kind: EnvelopeSchemaKind.errorFlag,
      errorPath: errorPath,
      dataPath: dataPath,
      messagePath: messagePath,
      codePath: codePath,
      detailsPath: detailsPath,
      classify: (Object? body, int httpStatus) {
        return _classifyErrorFlag(
          body: body,
          httpStatus: httpStatus,
          errorPath: errorPath,
          dataPath: dataPath,
          messagePath: messagePath,
          codePath: codePath,
          detailsPath: detailsPath,
        );
      },
    );
  }

  /// Builds a status-flag schema.
  ///
  /// Reads the value at [statusPath]. App [successValues] are checked first,
  /// then [failureValues], then the built-in rules. Strings match after trim
  /// and lowercase. Numbers match with `==`, so `1200` matches `1200.0`.
  ///
  /// Built-in success: `true`, `1`, `1.0`, a whole number from `200` to
  /// `299`, and the strings `true`, `1`, `success`, `ok`, or a whole number
  /// in that range (`"201"`).
  ///
  /// Built-in failure: `false`, `0`, `0.0`, a whole number from `400` to
  /// `599`, and the strings `false`, `0`, `error`, `fail`, or a whole number
  /// in that range (`"400"`).
  ///
  /// Any other present value is a contract violation. A missing [statusPath]
  /// is a contract violation. A missing [dataPath] is success with null data.
  /// A path is a list of keys. One segment is a top-level key.
  factory EnvelopeSchema.statusFlag({
    List<String> statusPath = _statusPathDefault,
    List<String> dataPath = _dataPathDefault,
    List<String> messagePath = _messagePathDefault,
    List<String> codePath = _codePathDefault,
    List<String> detailsPath = _detailsPathDefault,
    List<Object> successValues = const <Object>[],
    List<Object> failureValues = const <Object>[],
  }) {
    return EnvelopeSchema._(
      kind: EnvelopeSchemaKind.statusFlag,
      statusPath: statusPath,
      dataPath: dataPath,
      messagePath: messagePath,
      codePath: codePath,
      detailsPath: detailsPath,
      successValues: successValues,
      failureValues: failureValues,
      classify: (Object? body, int httpStatus) {
        return _classifyStatusFlag(
          body: body,
          httpStatus: httpStatus,
          statusPath: statusPath,
          dataPath: dataPath,
          messagePath: messagePath,
          codePath: codePath,
          detailsPath: detailsPath,
          successValues: successValues,
          failureValues: failureValues,
        );
      },
    );
  }

  /// Classifies from the HTTP status code.
  ///
  /// HTTP `200`–`299`, including `201`, is success. A JSON field named
  /// `status` does not decide success. An empty [dataPath] passes the whole
  /// body through. A non-empty [dataPath] peels that value, and
  /// `Decoders.list` / `PageLocator` paths then start at the peeled value.
  ///
  /// [messagePath] and [codePath] are read on failure. A missing or blank
  /// code falls back to the HTTP status string. Omit [detailsPath] to keep
  /// the `details`, then `errors`, then `fields` chain. Set [detailsPath] to
  /// read only that path.
  factory EnvelopeSchema.httpOnly({
    List<String> dataPath = const <String>[],
    List<String> messagePath = _messagePathDefault,
    List<String> codePath = _codePathDefault,
    List<String>? detailsPath,
  }) {
    return EnvelopeSchema._(
      kind: EnvelopeSchemaKind.httpOnly,
      dataPath: dataPath,
      messagePath: messagePath,
      codePath: codePath,
      detailsPath: detailsPath,
      classify: (Object? body, int httpStatus) {
        return _classifyHttpOnly(
          body: body,
          httpStatus: httpStatus,
          dataPath: dataPath,
          messagePath: messagePath,
          codePath: codePath,
          detailsPath: detailsPath,
        );
      },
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
  factory EnvelopeSchema.custom({required EnvelopeClassifier classify}) {
    return EnvelopeSchema._(
      kind: EnvelopeSchemaKind.custom,
      classify: classify,
    );
  }

  /// Which preset produced this schema.
  final EnvelopeSchemaKind kind;

  /// Classifier invoked by [EnvelopeDecoder].
  final EnvelopeClassifier classify;

  /// Path of the boolean error flag, when this schema uses one.
  final List<String>? errorPath;

  /// Path of the status flag, when this schema uses one.
  final List<String>? statusPath;

  /// Path of the success payload. Empty for [EnvelopeSchema.httpOnly] means
  /// the whole body.
  final List<String>? dataPath;

  /// Path of the backend message, when this schema reads one.
  final List<String>? messagePath;

  /// Path of the backend code, when this schema reads one.
  final List<String>? codePath;

  /// Path of the validation payload. Null on [EnvelopeSchema.httpOnly] means
  /// the `details` / `errors` / `fields` chain.
  final List<String>? detailsPath;

  /// Extra status values that mean success for [EnvelopeSchema.statusFlag].
  final List<Object> successValues;

  /// Extra status values that mean failure for [EnvelopeSchema.statusFlag].
  final List<Object> failureValues;
}

/// Identifies which [EnvelopeSchema] preset is in use.
enum EnvelopeSchemaKind {
  /// Boolean `error` flag schema.
  errorFlag,

  /// Status / success flag schema.
  statusFlag,

  /// HTTP-status-only schema.
  httpOnly,

  /// Pass-through body schema.
  raw,

  /// User-supplied classifier.
  custom,
}

/// Classifies a response body and HTTP status into an [EnvelopeClassification].
typedef EnvelopeClassifier =
    EnvelopeClassification Function(Object? body, int httpStatus);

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

const List<String> _errorPathDefault = <String>['error'];
const List<String> _statusPathDefault = <String>['success'];
const List<String> _dataPathDefault = <String>['data'];
const List<String> _messagePathDefault = <String>['message'];
const List<String> _codePathDefault = <String>['code'];
const List<String> _detailsPathDefault = <String>['details'];

final class _PathRead {
  const _PathRead.missing() : value = null, isMissing = true;

  const _PathRead.found(this.value) : isMissing = false;

  final Object? value;
  final bool isMissing;
}

enum _StatusSignal { success, failure, unrecognized }

EnvelopeClassification _classifyErrorFlag({
  required Object? body,
  required int httpStatus,
  required List<String> errorPath,
  required List<String> dataPath,
  required List<String> messagePath,
  required List<String> codePath,
  required List<String> detailsPath,
}) {
  final EnvelopeClassification? transport = _classifyTransportFailure(
    body: body,
    httpStatus: httpStatus,
    messagePath: messagePath,
    codePath: codePath,
    detailsPath: detailsPath,
  );
  if (transport != null) {
    return transport;
  }
  if (body is! Map) {
    return _objectMismatch(body, errorPath);
  }
  final _PathRead flag = _readPath(body, errorPath);
  if (flag.isMissing) {
    return _missingKey(body, errorPath);
  }
  final bool? isError = _parseBoolFlag(flag.value);
  if (isError == null) {
    return _unrecognizedFlag(body, errorPath, 'a boolean-compatible value');
  }
  if (isError) {
    return _flagFailure(
      body: body,
      httpStatus: httpStatus,
      messagePath: messagePath,
      codePath: codePath,
      detailsPath: detailsPath,
    );
  }
  return _flagSuccess(
    body: body,
    dataPath: dataPath,
    excluded: <List<String>>[
      errorPath,
      dataPath,
      messagePath,
      codePath,
      detailsPath,
    ],
  );
}

EnvelopeClassification _classifyStatusFlag({
  required Object? body,
  required int httpStatus,
  required List<String> statusPath,
  required List<String> dataPath,
  required List<String> messagePath,
  required List<String> codePath,
  required List<String> detailsPath,
  required List<Object> successValues,
  required List<Object> failureValues,
}) {
  final EnvelopeClassification? transport = _classifyTransportFailure(
    body: body,
    httpStatus: httpStatus,
    messagePath: messagePath,
    codePath: codePath,
    detailsPath: detailsPath,
  );
  if (transport != null) {
    return transport;
  }
  if (body is! Map) {
    return _objectMismatch(body, statusPath);
  }
  final _PathRead flag = _readPath(body, statusPath);
  if (flag.isMissing) {
    return _missingKey(body, statusPath);
  }
  final _StatusSignal signal = _parseStatusSignal(
    flag.value,
    successValues,
    failureValues,
  );
  if (signal == _StatusSignal.unrecognized) {
    return _unrecognizedFlag(body, statusPath, 'a recognized status value');
  }
  if (signal == _StatusSignal.failure) {
    return _flagFailure(
      body: body,
      httpStatus: httpStatus,
      messagePath: messagePath,
      codePath: codePath,
      detailsPath: detailsPath,
    );
  }
  return _flagSuccess(
    body: body,
    dataPath: dataPath,
    excluded: <List<String>>[
      statusPath,
      dataPath,
      messagePath,
      codePath,
      detailsPath,
    ],
  );
}

EnvelopeClassification _classifyHttpOnly({
  required Object? body,
  required int httpStatus,
  required List<String> dataPath,
  required List<String> messagePath,
  required List<String> codePath,
  required List<String>? detailsPath,
}) {
  if (_httpOnlyNeedsObject(
        dataPath: dataPath,
        messagePath: messagePath,
        detailsPath: detailsPath,
      ) &&
      body is! Map) {
    return EnvelopeClassification.mismatch(
      reason: 'Expected a JSON object, got ${_typeName(body)}',
    );
  }
  final EnvelopeClassification? transport = _classifyTransportFailure(
    body: body,
    httpStatus: httpStatus,
    messagePath: messagePath,
    codePath: codePath,
    detailsPath: detailsPath,
  );
  if (transport != null) {
    return transport;
  }
  if (dataPath.isEmpty) {
    return EnvelopeClassification.success(data: body);
  }
  if (body is! Map) {
    return EnvelopeClassification.mismatch(
      reason: 'Expected a JSON object, got ${_typeName(body)}',
    );
  }
  final Map<dynamic, dynamic> map = body;
  final _PathRead data = _readPath(map, dataPath);
  if (data.isMissing) {
    return _missingKey(map, dataPath);
  }
  return EnvelopeClassification.success(
    data: data.value,
    extras: _extrasExcluding(
      _asStringKeyedMap(map),
      _rootKeys(<List<String>?>[dataPath, messagePath, codePath, detailsPath]),
    ),
  );
}

EnvelopeClassification? _classifyTransportFailure({
  required Object? body,
  required int httpStatus,
  required List<String> messagePath,
  required List<String> codePath,
  required List<String>? detailsPath,
}) {
  if (httpStatus >= 200 && httpStatus < 300) {
    return null;
  }
  final String? message = _messageAt(body, messagePath);
  final String code = _codeAt(
    body,
    codePath,
    httpStatus: httpStatus,
    useStatusFallback: true,
  )!;
  if (httpStatus == 401) {
    return EnvelopeClassification.failure(
      Unauthorized(code: code, message: message),
    );
  }
  final Map<String, List<String>> fields = _validationFieldsFromValue(
    _readDetails(body, detailsPath, chainIfDefaultMissing: true),
  );
  if (httpStatus == 422) {
    return EnvelopeClassification.failure(
      ValidationError(fields: fields, code: code, message: message),
    );
  }
  return EnvelopeClassification.failure(
    HttpError(statusCode: httpStatus, code: code, message: message),
  );
}

EnvelopeClassification _flagFailure({
  required Object? body,
  required int httpStatus,
  required List<String> messagePath,
  required List<String> codePath,
  required List<String> detailsPath,
}) {
  return EnvelopeClassification.failure(
    _businessOrValidationError(
      code: _codeAt(
        body,
        codePath,
        httpStatus: httpStatus,
        useStatusFallback: false,
      ),
      message: _messageAt(body, messagePath),
      details: _readDetails(body, detailsPath, chainIfDefaultMissing: false),
      httpStatus: httpStatus,
    ),
  );
}

EnvelopeClassification _flagSuccess({
  required Map<dynamic, dynamic> body,
  required List<String> dataPath,
  required List<List<String>> excluded,
}) {
  final _PathRead data = _readPath(body, dataPath);
  return EnvelopeClassification.success(
    data: data.isMissing ? null : data.value,
    extras: _extrasExcluding(_asStringKeyedMap(body), _rootKeys(excluded)),
  );
}

bool _httpOnlyNeedsObject({
  required List<String> dataPath,
  required List<String> messagePath,
  required List<String>? detailsPath,
}) {
  return dataPath.isNotEmpty || messagePath.length > 1 || detailsPath != null;
}

_PathRead _readPath(Object? root, List<String> path) {
  if (path.isEmpty) {
    return _PathRead.found(root);
  }
  Object? cursor = root;
  for (final String segment in path) {
    if (cursor is! Map) {
      return const _PathRead.missing();
    }
    final Map<String, Object?> map = _asStringKeyedMap(cursor);
    if (!map.containsKey(segment)) {
      return const _PathRead.missing();
    }
    cursor = map[segment];
  }
  return _PathRead.found(cursor);
}

String? _messageAt(Object? body, List<String> messagePath) {
  if (body is String) {
    return body;
  }
  final _PathRead read = _readPath(body, messagePath);
  if (read.isMissing) {
    return null;
  }
  return _readString(read.value);
}

String? _codeAt(
  Object? body,
  List<String> codePath, {
  required int httpStatus,
  required bool useStatusFallback,
}) {
  final _PathRead read = _readPath(body, codePath);
  final String? code = read.isMissing ? null : _readString(read.value);
  if (code != null && code.trim().isNotEmpty) {
    return code;
  }
  if (useStatusFallback) {
    return '$httpStatus';
  }
  return null;
}

Object? _readDetails(
  Object? body,
  List<String>? detailsPath, {
  required bool chainIfDefaultMissing,
}) {
  if (detailsPath == null) {
    return _detailsFromChain(body);
  }
  final _PathRead read = _readPath(body, detailsPath);
  if (!read.isMissing) {
    return read.value;
  }
  if (chainIfDefaultMissing && _isDefaultDetailsPath(detailsPath)) {
    return _detailsFromChain(body);
  }
  return null;
}

bool _isDefaultDetailsPath(List<String> path) {
  return path.length == 1 && path.single == 'details';
}

Object? _detailsFromChain(Object? body) {
  if (body is! Map) {
    return null;
  }
  final Map<String, Object?> map = _asStringKeyedMap(body);
  return map['details'] ?? map['errors'] ?? map['fields'];
}

_StatusSignal _parseStatusSignal(
  Object? value,
  List<Object> successValues,
  List<Object> failureValues,
) {
  if (_matchesAny(value, successValues)) {
    return _StatusSignal.success;
  }
  if (_matchesAny(value, failureValues)) {
    return _StatusSignal.failure;
  }
  final bool? builtin = _builtinStatus(value);
  if (builtin == null) {
    return _StatusSignal.unrecognized;
  }
  if (builtin) {
    return _StatusSignal.success;
  }
  return _StatusSignal.failure;
}

bool _matchesAny(Object? value, List<Object> expectedValues) {
  for (final Object expected in expectedValues) {
    if (_matchesListedValue(value, expected)) {
      return true;
    }
  }
  return false;
}

bool _matchesListedValue(Object? value, Object expected) {
  if (expected is String) {
    if (value is! String) {
      return false;
    }
    return value.trim().toLowerCase() == expected.trim().toLowerCase();
  }
  if (expected is num && value is num) {
    return value == expected;
  }
  return value == expected;
}

bool? _builtinStatus(Object? value) {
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
    if (!_isWholeNumber(value)) {
      return null;
    }
    return _httpRangeSignal(value.toInt());
  }
  if (value is! String) {
    return null;
  }
  final String normalized = value.trim().toLowerCase();
  if (normalized == 'true' ||
      normalized == '1' ||
      normalized == 'success' ||
      normalized == 'ok') {
    return true;
  }
  if (normalized == 'false' ||
      normalized == '0' ||
      normalized == 'error' ||
      normalized == 'fail') {
    return false;
  }
  final int? parsed = int.tryParse(normalized);
  if (parsed == null) {
    return null;
  }
  return _httpRangeSignal(parsed);
}

bool? _httpRangeSignal(int value) {
  if (value >= 200 && value <= 299) {
    return true;
  }
  if (value >= 400 && value <= 599) {
    return false;
  }
  return null;
}

bool _isWholeNumber(num value) {
  return value == value.roundToDouble();
}

EnvelopeClassification _objectMismatch(Object? body, List<String> path) {
  return EnvelopeClassification.mismatch(
    reason:
        'Expected a JSON object with "${_pathLabel(path)}", '
        'got ${_typeName(body)}',
  );
}

EnvelopeClassification _missingKey(Object? body, List<String> path) {
  return EnvelopeClassification.mismatch(
    reason: 'Missing required key "${_pathLabel(path)}"',
    observedKeys: _observedKeys(body),
  );
}

EnvelopeClassification _unrecognizedFlag(
  Object? body,
  List<String> path,
  String expectation,
) {
  return EnvelopeClassification.mismatch(
    reason: 'Key "${_pathLabel(path)}" is not $expectation',
    observedKeys: _observedKeys(body),
  );
}

String _pathLabel(List<String> path) {
  return path.join('.');
}

List<String> _observedKeys(Object? body) {
  if (body is! Map) {
    return const <String>[];
  }
  return _asStringKeyedMap(body).keys.toList(growable: false);
}

Set<String> _rootKeys(Iterable<List<String>?> paths) {
  return <String>{
    for (final List<String>? path in paths)
      if (path != null && path.isNotEmpty) path.first,
  };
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
