import 'package:dio/dio.dart';

import '../decode/decoders.dart';
import '../envelope/envelope_decoder.dart';
import '../envelope/envelope_payload.dart';
import '../envelope/envelope_schema.dart';
import '../result/api_result.dart';
import 'dio_api_error.dart';

/// Decodes a Dio [Response] with an [EnvelopeSchema].
extension DioEnvelope on Response<dynamic> {
  /// Classifies this response and maps envelope data with [decode].
  ApiResult<T> decodeEnvelope<T>({
    required EnvelopeSchema schema,
    required Decoder<T> decode,
    bool strict = true,
    String? endpoint,
  }) {
    return EnvelopeDecoder(schema: schema, strict: strict).decodeAs(
      body: data,
      httpStatus: statusCode ?? 0,
      decodePayload: decode,
      endpoint: endpoint ?? realUri.path,
    );
  }

  /// Classifies this response and maps the full [EnvelopePayload].
  ApiResult<T> decodeEnvelopePayload<T>({
    required EnvelopeSchema schema,
    required T Function(EnvelopePayload payload) decode,
    bool strict = true,
    String? endpoint,
  }) {
    return EnvelopeDecoder(schema: schema, strict: strict).decodeMapped(
      body: data,
      httpStatus: statusCode ?? 0,
      decodePayload: decode,
      endpoint: endpoint ?? realUri.path,
    );
  }
}

/// Awaits a Dio call, then classifies the response (or maps [DioException]).
extension DioEnvelopeFuture on Future<Response<dynamic>> {
  /// Sends the request and decodes envelope data with [decode].
  Future<ApiResult<T>> decodeEnvelope<T>({
    required EnvelopeSchema schema,
    required Decoder<T> decode,
    bool strict = true,
    String endpoint = 'unknown',
  }) async {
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
    required EnvelopeSchema schema,
    required T Function(EnvelopePayload payload) decode,
    bool strict = true,
    String endpoint = 'unknown',
  }) async {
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
  required EnvelopeSchema schema,
  required bool strict,
  required String endpoint,
  Decoder<T>? decode,
  T Function(EnvelopePayload payload)? decodePayload,
}) async {
  final EnvelopeDecoder decoder = EnvelopeDecoder(
    schema: schema,
    strict: strict,
  );
  try {
    final Response<dynamic> response = await request;
    return _classify(
      decoder: decoder,
      response: response,
      endpoint: endpoint,
      decode: decode,
      decodePayload: decodePayload,
    );
  } on DioException catch (error) {
    final Response<dynamic>? response = error.response;
    if (response != null) {
      return _classify(
        decoder: decoder,
        response: response,
        endpoint: endpoint,
        decode: decode,
        decodePayload: decodePayload,
      );
    }
    return ApiFailure<T>(error.toApiError());
  }
}

ApiResult<T> _classify<T>({
  required EnvelopeDecoder decoder,
  required Response<dynamic> response,
  required String endpoint,
  required Decoder<T>? decode,
  required T Function(EnvelopePayload payload)? decodePayload,
}) {
  if (decodePayload != null) {
    return decoder.decodeMapped(
      body: response.data,
      httpStatus: response.statusCode ?? 0,
      decodePayload: decodePayload,
      endpoint: endpoint,
    );
  }
  return decoder.decodeAs(
    body: response.data,
    httpStatus: response.statusCode ?? 0,
    decodePayload: decode!,
    endpoint: endpoint,
  );
}
