/// Ensures concurrent callers share a single in-flight [action].
///
/// Used so N parallel 401s trigger exactly one token refresh.
final class SingleFlight<T> {
  /// Creates an idle single-flight gate.
  SingleFlight();

  Future<T>? _inFlight;

  /// Runs [action] or joins the existing in-flight future.
  Future<T> run(Future<T> Function() action) {
    final Future<T>? existing = _inFlight;
    if (existing != null) {
      return existing;
    }
    final Future<T> started = action();
    _inFlight = started;
    return started.whenComplete(() {
      if (identical(_inFlight, started)) {
        _inFlight = null;
      }
    });
  }

  /// Whether a call is currently in flight.
  bool get hasInFlight => _inFlight != null;
}
