import '../error/api_error.dart';

/// Sealed success-or-failure result for a single API call.
///
/// Failures never throw across the package boundary; they surface as
/// [ApiFailure]. Programming mistakes such as schema misconfiguration may
/// still throw a contract error when strict mode is enabled.
sealed class ApiResult<T> {
  /// Creates an API result.
  const ApiResult();

  /// Whether this result is an [ApiSuccess].
  bool get isSuccess => this is ApiSuccess<T>;

  /// Whether this result is an [ApiFailure].
  bool get isFailure => this is ApiFailure<T>;

  /// Success payload, or `null` when this is a failure.
  T? get dataOrNull => switch (this) {
        ApiSuccess<T>(:final T data) => data,
        ApiFailure<T>() => null,
      };

  /// Failure error, or `null` when this is a success.
  ApiError? get errorOrNull => switch (this) {
        ApiSuccess<T>() => null,
        ApiFailure<T>(:final ApiError error) => error,
      };

  /// Maps the success payload with [transform], leaving failures unchanged.
  ApiResult<R> map<R>(R Function(T data) transform) {
    return switch (this) {
      ApiSuccess<T>(:final T data) => ApiSuccess<R>(transform(data)),
      ApiFailure<T>(:final ApiError error) => ApiFailure<R>(error),
    };
  }

  /// Exhaustive fold over success and failure branches.
  R fold<R>({
    required R Function(T data) onSuccess,
    required R Function(ApiError error) onFailure,
  }) {
    return switch (this) {
      ApiSuccess<T>(:final T data) => onSuccess(data),
      ApiFailure<T>(:final ApiError error) => onFailure(error),
    };
  }
}

/// Successful API call carrying [data].
final class ApiSuccess<T> extends ApiResult<T> {
  /// Creates a successful result.
  const ApiSuccess(this.data);

  /// Decoded response payload.
  final T data;
}

/// Failed API call carrying [error].
final class ApiFailure<T> extends ApiResult<T> {
  /// Creates a failed result.
  const ApiFailure(this.error);

  /// Structured failure reason.
  final ApiError error;
}
