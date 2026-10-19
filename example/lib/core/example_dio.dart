import 'package:api_kit/api_kit.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Live Dio client. Defaults to https://jsonplaceholder.typicode.com/
Dio createExampleDio({
  String baseUrl = 'https://jsonplaceholder.typicode.com/',
  bool enableDioLog = kDebugMode,
}) {
  final Dio dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: <String, String>{'User-Agent': 'api_kit_example'},
    ),
  );
  dio.configureApiKit(schema: EnvelopeSchema.httpOnly());
  dio.interceptors.add(ApiLogInterceptor(enabled: enableDioLog));
  return dio;
}
