import 'package:dio/dio.dart';

import '../error/api_error.dart';

/// Maps a [DioException] to the sealed [ApiError] taxonomy.
extension DioApiError on DioException {
  /// Converts this exception into a structured [ApiError].
  ///
  /// HTTP 401/422 with a body are still mapped here for transport failures.
  /// Prefer [DioEnvelope] so envelope schemas classify the body first.
  ApiError toApiError() {
    if (CancelToken.isCancel(this) || type == DioExceptionType.cancel) {
      return RequestCancelled(message: message);
    }
    return switch (type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout =>
        RequestTimeout(message: message),
      DioExceptionType.badCertificate => TlsError(message: message),
      DioExceptionType.connectionError || DioExceptionType.unknown =>
        NetworkUnavailable(message: message),
      DioExceptionType.badResponse => _httpErrorFromResponse(),
      DioExceptionType.cancel => RequestCancelled(message: message),
    };
  }

  ApiError _httpErrorFromResponse() {
    final int statusCode = response?.statusCode ?? 0;
    final String? bodyMessage = _messageFromBody(response?.data);
    if (statusCode == 401) {
      return Unauthorized(code: '401', message: bodyMessage ?? message);
    }
    if (statusCode == 422) {
      return ValidationError(
        fields: const <String, List<String>>{},
        code: '422',
        message: bodyMessage ?? message,
      );
    }
    return HttpError(
      statusCode: statusCode,
      code: '$statusCode',
      message: bodyMessage ?? message,
    );
  }
}

String? _messageFromBody(Object? body) {
  if (body is Map) {
    final Object? message = body['message'];
    if (message is String) {
      return message;
    }
  }
  if (body is String) {
    return body;
  }
  return null;
}
