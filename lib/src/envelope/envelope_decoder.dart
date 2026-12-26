import '../error/api_error.dart';
import '../error/api_error_log.dart';
import '../result/api_result.dart';
import 'api_contract_error.dart';
import 'envelope_payload.dart';
import 'envelope_schema.dart';

/// Decodes a raw response body using an [EnvelopeSchema].
///
/// When [strict] is `true` (the default), schema mismatches throw
/// [ApiContractError] so misconfiguration fails loudly in development.
/// When `false`, mismatches become [ApiFailure] with a [DecodingError].
final class EnvelopeDecoder {
  /// Creates a decoder for [schema].
  const EnvelopeDecoder({required this.schema, this.strict = true});

  /// Envelope contract used for classification.
  final EnvelopeSchema schema;

  /// Whether contract mismatches throw instead of becoming failures.
  final bool strict;

  /// Classifies [body] under [httpStatus] into an [EnvelopePayload].
  ///
  /// [endpoint] is included in [ApiContractError] when it is set and [strict].
  ApiResult<EnvelopePayload> decode({
    required Object? body,
    required int httpStatus,
    String? endpoint,
  }) {
    final EnvelopeClassification classification = schema.classify(
      body,
      httpStatus,
    );
    switch (classification) {
      case EnvelopeSuccessClassification(
        :final Object? data,
        :final Map<String, Object?> extras,
      ):
        return ApiSuccess<EnvelopePayload>(
          EnvelopePayload(data: data, extras: extras),
        );
      case EnvelopeFailureClassification(:final ApiError error):
        reportApiError(error, stackTrace: StackTrace.current);
        return ApiFailure<EnvelopePayload>(error);
      case final EnvelopeMismatchClassification mismatch:
        return _handleMismatch(
          classification: mismatch,
          httpStatus: httpStatus,
          endpoint: endpoint,
        );
    }
  }

  /// Classifies then applies [decodePayload] to the extracted data.
  ApiResult<T> decodeAs<T>({
    required Object? body,
    required int httpStatus,
    required T Function(Object? data) decodePayload,
    String? endpoint,
  }) {
    final ApiResult<EnvelopePayload> envelope = decode(
      body: body,
      httpStatus: httpStatus,
      endpoint: endpoint,
    );
    return switch (envelope) {
      ApiFailure<EnvelopePayload>(:final ApiError error) => ApiFailure<T>(
        error,
      ),
      ApiSuccess<EnvelopePayload>(:final EnvelopePayload data) => _catchDecode(
        () => decodePayload(data.data),
      ),
    };
  }

  /// Classifies then applies [decodePayload] to the full envelope.
  ApiResult<T> decodeMapped<T>({
    required Object? body,
    required int httpStatus,
    required T Function(EnvelopePayload payload) decodePayload,
    String? endpoint,
  }) {
    final ApiResult<EnvelopePayload> envelope = decode(
      body: body,
      httpStatus: httpStatus,
      endpoint: endpoint,
    );
    return switch (envelope) {
      ApiFailure<EnvelopePayload>(:final ApiError error) => ApiFailure<T>(
        error,
      ),
      ApiSuccess<EnvelopePayload>(:final EnvelopePayload data) => _catchDecode(
        () => decodePayload(data),
      ),
    };
  }

  ApiResult<EnvelopePayload> _handleMismatch({
    required EnvelopeMismatchClassification classification,
    required int httpStatus,
    required String? endpoint,
  }) {
    final DecodingError error = DecodingError(
      message: classification.reason,
      stackTrace: StackTrace.current,
    );
    reportApiError(error);
    if (strict) {
      throw ApiContractError(
        endpoint: endpoint,
        reason: classification.reason,
        observedKeys: classification.observedKeys,
        httpStatus: httpStatus,
      );
    }
    return ApiFailure<EnvelopePayload>(error);
  }

  ApiResult<T> _catchDecode<T>(T Function() decodePayload) {
    try {
      return ApiSuccess<T>(decodePayload());
    } on Object catch (error, stackTrace) {
      final DecodingError decodingError = DecodingError(
        message: error.toString(),
        stackTrace: stackTrace,
      );
      reportApiError(decodingError);
      return ApiFailure<T>(decodingError);
    }
  }
}
