/// Receives authentication lifecycle signals from the networking layer.
///
/// The package never navigates or clears app state; the host decides whether
/// to log out, show a login screen, or ignore the event.
abstract interface class AuthEventSink {
  /// Called when a request is definitively unauthorized.
  Future<void> onUnauthorized();
}
