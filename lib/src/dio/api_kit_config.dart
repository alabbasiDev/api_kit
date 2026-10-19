import 'package:dio/dio.dart';

import '../envelope/envelope_schema.dart';

/// Key written into [RequestOptions.extra] by [ApiKitDio.configureApiKit].
const String apiKitConfigExtraKey = 'api_kit.config';

/// Default envelope settings copied onto each Dio request.
final class ApiKitConfig {
  /// Creates settings for [schema].
  ///
  /// When [showEndpointOnError] is false, a contract error omits the request
  /// path unless the caller passes `endpoint` to `decodeEnvelope`.
  const ApiKitConfig({
    required this.schema,
    this.showEndpointOnError = true,
  });

  /// Envelope used when a decode call does not pass its own schema.
  final EnvelopeSchema schema;

  /// Whether contract errors include the request path.
  final bool showEndpointOnError;
}

/// Attaches [ApiKitConfig] to a [Dio] client.
extension ApiKitDio on Dio {
  /// Stores [schema] for later `decodeEnvelope` calls on this client.
  ///
  /// A schema passed to `decodeEnvelope` still overrides this default.
  /// Set [showEndpointOnError] to false to leave the request path off a
  /// contract error unless that call passes `endpoint`.
  void configureApiKit({
    required EnvelopeSchema schema,
    bool showEndpointOnError = true,
  }) {
    options.extra[apiKitConfigExtraKey] = ApiKitConfig(
      schema: schema,
      showEndpointOnError: showEndpointOnError,
    );
  }
}
