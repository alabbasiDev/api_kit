import '../envelope/envelope_decoder.dart';
import '../envelope/envelope_payload.dart';
import '../envelope/envelope_schema.dart';
import '../error/api_error.dart';
import '../result/api_result.dart';

/// One captured real (or fixture) response for schema conformance.
final class EnvelopeFixtureCase {
  /// Creates a conformance case.
  const EnvelopeFixtureCase({
    required this.name,
    required this.body,
    required this.httpStatus,
    required this.expectSuccess,
    this.expectedErrorType,
  });

  /// Human-readable case name (shown in issue messages).
  final String name;

  /// Raw response body.
  final Object? body;

  /// HTTP status associated with the body.
  final int httpStatus;

  /// Whether decoding should yield [ApiSuccess].
  final bool expectSuccess;

  /// When [expectSuccess] is false, optional expected [ApiError] runtime type.
  final Type? expectedErrorType;
}

/// Validates an [EnvelopeSchema] against captured fixture responses.
///
/// Returns human-readable issue strings; an empty list means conformance.
/// Consuming apps call this from CI (`expect(issues, isEmpty)`).
abstract final class EnvelopeSchemaConformance {
  /// Prevents instantiation.
  const EnvelopeSchemaConformance._();

  /// Checks [schema] against [cases].
  static List<String> check({
    required EnvelopeSchema schema,
    required List<EnvelopeFixtureCase> cases,
    bool strict = true,
  }) {
    final EnvelopeDecoder decoder = EnvelopeDecoder(
      schema: schema,
      strict: strict,
    );
    final List<String> issues = <String>[];
    for (final EnvelopeFixtureCase fixture in cases) {
      try {
        final ApiResult<EnvelopePayload> result = decoder.decode(
          body: fixture.body,
          httpStatus: fixture.httpStatus,
          endpoint: fixture.name,
        );
        _appendResultIssues(issues, fixture, result);
      } on Object catch (error) {
        if (fixture.expectSuccess) {
          issues.add(
            '${fixture.name}: expected success but threw ${error.runtimeType}: '
            '$error',
          );
        }
      }
    }
    return issues;
  }

  static void _appendResultIssues(
    List<String> issues,
    EnvelopeFixtureCase fixture,
    ApiResult<EnvelopePayload> result,
  ) {
    if (fixture.expectSuccess) {
      if (result is! ApiSuccess<EnvelopePayload>) {
        issues.add(
          '${fixture.name}: expected success, got failure '
          '${result.errorOrNull.runtimeType}',
        );
      }
      return;
    }
    if (result is! ApiFailure<EnvelopePayload>) {
      issues.add('${fixture.name}: expected failure, got success');
      return;
    }
    final Type? expectedType = fixture.expectedErrorType;
    if (expectedType == null) {
      return;
    }
    final ApiError? error = result.errorOrNull;
    if (error == null || error.runtimeType != expectedType) {
      issues.add(
        '${fixture.name}: expected error type $expectedType, '
        'got ${error.runtimeType}',
      );
    }
  }
}
