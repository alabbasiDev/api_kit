import 'token_store.dart';

/// Process-local [TokenStore] suitable for tests and short-lived sessions.
final class InMemoryTokenStore implements TokenStore {
  /// Creates an empty store, or seeds it with [initialToken].
  InMemoryTokenStore({String? initialToken}) : _token = initialToken;

  String? _token;

  @override
  Future<String?> readAccessToken() async => _token;

  @override
  Future<void> writeAccessToken(String token) async {
    _token = token;
  }

  @override
  Future<void> clearAccessToken() async {
    _token = null;
  }
}
