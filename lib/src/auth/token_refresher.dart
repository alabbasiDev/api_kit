/// Optional token refresh strategy.
///
/// When omitted, HTTP 401 responses are not retried. Implementations should
/// use a dedicated Dio instance that does not re-enter
/// [BearerAuthInterceptor].
abstract interface class TokenRefresher {
  /// Returns a fresh access token, or `null` when refresh is not possible.
  Future<String?> refresh();
}
