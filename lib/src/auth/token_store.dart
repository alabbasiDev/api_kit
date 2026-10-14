/// App-owned access-token persistence.
///
/// Implementations may use secure storage, memory, or any other backend.
/// This package never navigates or logs the user out.
abstract interface class TokenStore {
  /// Returns the current access token, or `null` when unauthenticated.
  Future<String?> readAccessToken();

  /// Persists a new access token after login or refresh.
  Future<void> writeAccessToken(String token);

  /// Clears the stored access token.
  Future<void> clearAccessToken();
}
