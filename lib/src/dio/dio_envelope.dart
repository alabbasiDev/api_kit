import 'package:dio/dio.dart';

import '../decode/decoders.dart';
import '../error/api_error.dart';
import '../error/api_error_log.dart';
import '../envelope/envelope_decoder.dart';
import '../envelope/envelope_payload.dart';
import '../envelope/envelope_schema.dart';
import '../result/api_result.dart';
import 'api_kit_config.dart';
import 'dio_api_error.dart';

/// Decodes a Dio [Response] with an [EnvelopeSchema].
///
/// [schema] may be omitted when the client was prepared with
/// [ApiKitDio.configureApiKit]. A schema passed here overrides that default.
extension DioEnvelope on Response<dynamic> {
  /// Classifies this response and maps envelope data with [decode].
  ApiResult<T> decodeEnvelope<T>({
    EnvelopeSchema? schema,
    required Decoder<T> decode,
    bool strict = true,
    String? endpoint,
  }) {
    return _classify(
      response: this,
      schema: schema,
      strict: strict,
      endpoint: endpoint,
      decode: decode,
    );
  }

  /// Classifies this response and maps the full [EnvelopePayload].
  ApiResult<T> decodeEnvelopePayload<T>({
    EnvelopeSchema? schema,
    required T Function(EnvelopePayload payload) decode,
    bool strict = true,
    String? endpoint,
  }) {
    return _classify(
      response: this,
      schema: schema,
      strict: strict,
      endpoint: endpoint,
      decodePayload: decode,
    );
  }
}

/// Awaits a Dio call, then classifies the response (or maps [DioException]).
extension DioEnvelopeFuture on Future<Response<dynamic>> {
  /// Sends the request and decodes envelope data with [decode].
  Future<ApiResult<T>> decodeEnvelope<T>({
    EnvelopeSchema? schema,
    required Decoder<T> decode,
    bool strict = true,
    String? endpoint,
  }) {
    return _decodeAfterCall(
      request: this,
      schema: schema,
      strict: strict,
      endpoint: endpoint,
      decode: decode,
    );
  }

  /// Sends the request and decodes the full [EnvelopePayload].
  Future<ApiResult<T>> decodeEnvelopePayload<T>({
    EnvelopeSchema? schema,
    required T Function(EnvelopePayload payload) decode,
    bool strict = true,
    String? endpoint,
  }) {
    return _decodeAfterCall(
      request: this,
      schema: schema,
      strict: strict,
      endpoint: endpoint,
      decodePayload: decode,
    );
  }
}

Future<ApiResult<T>> _decodeAfterCall<T>({
  required Future<Response<dynamic>> request,
  required EnvelopeSchema? schema,
  required bool strict,
  required String? endpoint,
  Decoder<T>? decode,
  T Function(EnvelopePayload payload)? decodePayload,
}) async {
  try {
    final Response<dynamic> response = await request;
    return _classify(
      response: response,
      schema: schema,
      strict: strict,
      endpoint: endpoint,
      decode: decode,
      decodePayload: decodePayload,
    );
  } on DioException catch (error) {
    final Response<dynamic>? response = error.response;
    if (response != null) {
      return _classify(
        response: response,
        schema: schema,
        strict: strict,
        endpoint: endpoint,
        decode: decode,
        decodePayload: decodePayload,
      );
    }
    final ApiError apiError = error.toApiError();
    reportApiError(apiError, stackTrace: error.stackTrace);
    return ApiFailure<T>(apiError);
  }
}

ApiResult<T> _classify<T>({
  required Response<dynamic> response,
  required EnvelopeSchema? schema,
  required bool strict,
  required String? endpoint,
  Decoder<T>? decode,
  T Function(EnvelopePayload payload)? decodePayload,
}) {
  final RequestOptions options = response.requestOptions;
  final EnvelopeDecoder decoder = EnvelopeDecoder(
    schema: _requireSchema(schema: schema, options: options),
    strict: strict,
  );
  final String? resolvedEndpoint = _resolveEndpoint(
    endpoint: endpoint,
    options: options,
    response: response,
  );
  if (decodePayload != null) {
    return decoder.decodeMapped(
      body: response.data,
      httpStatus: response.statusCode ?? 0,
      decodePayload: decodePayload,
      endpoint: resolvedEndpoint,
    );
  }
  return decoder.decodeAs(
    body: response.data,
    httpStatus: response.statusCode ?? 0,
    decodePayload: decode!,
    endpoint: resolvedEndpoint,
  );
}

EnvelopeSchema _requireSchema({
  required EnvelopeSchema? schema,
  required RequestOptions options,
}) {
  if (schema != null) {
    return schema;
  }
  final ApiKitConfig? config = _readApiKitConfig(options);
  if (config != null) {
    return config.schema;
  }
  throw StateError(
    'No EnvelopeSchema. Call Dio.configureApiKit(schema: ...) '
    'or pass schema to decodeEnvelope.',
  );
}

String? _resolveEndpoint({
  required String? endpoint,
  required RequestOptions options,
  required Response<dynamic>? response,
}) {
  if (endpoint != null) {
    return endpoint;
  }
  final bool showEndpoint =
      _readApiKitConfig(options)?.showEndpointOnError ?? true;
  if (!showEndpoint) {
    return null;
  }
  if (response != null) {
    return response.realUri.path;
  }
  return options.uri.path;
}

ApiKitConfig? _readApiKitConfig(RequestOptions options) {
  final Object? value = options.extra[apiKitConfigExtraKey];
  if (value is ApiKitConfig) {
    return value;
  }
  return null;
}
