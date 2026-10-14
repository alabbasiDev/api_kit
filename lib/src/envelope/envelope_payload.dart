/// Extracted envelope payload after classification and before domain decoding.
final class EnvelopePayload {
  /// Creates a payload with optional [data] and retained top-level [extras].
  const EnvelopePayload({
    this.data,
    this.extras = const <String, Object?>{},
  });

  /// Value under the schema data key (or the whole body for raw/httpOnly).
  final Object? data;

  /// Top-level siblings retained for the host (for example `token`).
  final Map<String, Object?> extras;
}
