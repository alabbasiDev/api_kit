// import 'dart:convert';
// import 'dart:io';
//
// import 'package:dio/dio.dart';
// import 'package:flutter/foundation.dart';
//
// /// Low-level DNS / HTTP checks for the example app (not part of api_kit).
// abstract final class NetworkDiagnostics {
//   const NetworkDiagnostics._();
//
//   static const String host = 'jsonplaceholder.typicode.com';
//
//   /// Runs DNS lookup the same way Dart apps resolve hosts (not Chrome DoH).
//   static Future<String> runDnsLookup() async {
//     try {
//       final List<InternetAddress> addresses = await InternetAddress.lookup(
//         host,
//       );
//       if (addresses.isEmpty) {
//         return 'DNS: lookup returned no addresses for $host';
//       }
//       final String ips = addresses
//           .map((InternetAddress a) {
//             return a.address;
//           })
//           .join(', ');
//       return 'DNS OK for $host → $ips';
//     } on SocketException catch (error) {
//       return 'DNS FAIL for $host: ${error.message}\n'
//           'Apps use system/Wi‑Fi DNS. Chrome may use its own Secure DNS.';
//     }
//   }
//
//   /// Raw [HttpClient] GET — bypasses Dio to isolate the stack.
//   static Future<String> runRawHttpGet() async {
//     final HttpClient client = HttpClient();
//     try {
//       final HttpClientRequest request = await client.getUrl(
//         Uri.parse('https://$host/posts/1'),
//       );
//       final HttpClientResponse response = await request.close();
//       final String body = await response.transform(utf8.decoder).join();
//       return 'Raw HTTP ${response.statusCode}: '
//           '${body.length > 80 ? '${body.substring(0, 80)}…' : body}';
//     } on SocketException catch (error) {
//       return 'Raw HTTP FAIL: ${error.message}';
//     } on HandshakeException catch (error) {
//       return 'Raw HTTP TLS FAIL: $error';
//     } finally {
//       client.close(force: true);
//     }
//   }
//
//   /// Minimal Dio GET without api_kit decode.
//   static Future<String> runDioGet() async {
//     final Dio dio = Dio(
//       BaseOptions(
//         connectTimeout: const Duration(seconds: 15),
//         receiveTimeout: const Duration(seconds: 15),
//       ),
//     );
//     try {
//       final Response<dynamic> response = await dio.get<dynamic>(
//         'https://$host/posts/1',
//       );
//       return 'Dio OK ${response.statusCode}: ${response.data}';
//     } on DioException catch (error) {
//       return 'Dio FAIL [${error.type}]: ${error.message}';
//     } finally {
//       dio.close(force: true);
//     }
//   }
//
//   /// Full diagnostic report for the status panel.
//   static Future<String> runAll() async {
//     final String dns = await runDnsLookup();
//     final String raw = await runRawHttpGet();
//     final String dio = await runDioGet();
//     final String report = '$dns\n\n$raw\n\n$dio';
//     debugPrint('[NetworkDiagnostics]\n$report');
//     return report;
//   }
// }
