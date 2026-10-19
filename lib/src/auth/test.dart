// import 'dart:async';
// import 'dart:convert';
// import 'package:http/http.dart' as http;

// /// 1. Define a sealed class for explicit network states
// sealed class NetworkResponse {}

// class EnvelopeLoading extends NetworkResponse {}

// class EnvelopeSuccessClassification extends NetworkResponse {
//   final Object? data;
//   final Map<String, Object?> extras;

//   EnvelopeSuccessClassification({this.data, required this.extras});
// }

// class EnvelopeFailureClassification extends NetworkResponse {
//   final String errorMessage;
//   final int errorCode;

//   EnvelopeFailureClassification({
//     required this.errorMessage,
//     required this.errorCode,
//   });
// }

// /// 2. Service to fetch data from an external API
// class ApiService {
//   final http.Client _client;

//   ApiService({http.Client? client}) : _client = client ?? http.Client();

//   Future<NetworkResponse> fetchData(String url) async {
//     try {
//       final uri = Uri.parse(url);
//       final response = await _client.get(uri);

//       if (response.statusCode >= 200 && response.statusCode < 300) {
//         return EnvelopeSuccessClassification(
//           data: jsonDecode(response.body),
//           extras: {
//             'statusCode': response.statusCode,
//             'headers': response.headers,
//           },
//         );
//       } else {
//         return EnvelopeFailureClassification(
//           errorMessage:
//               'Server returned ${response.statusCode}: ${response.body}',
//           errorCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return EnvelopeFailureClassification(
//         errorMessage: 'Network exception: $e',
//         errorCode: 0,
//       );
//     }
//   }

//   void dispose() => _client.close();
// }

// /// 3. Processor utilizing Dart pattern matching for result handling
// void processResponse(NetworkResponse response) {
//   switch (response) {
//     case EnvelopeLoading():
//       print('⏳ Status: Fetching from API...');

//     case EnvelopeSuccessClassification(:final data, :final extras):
//       print('✅ Success received!');
//       print('   Data payload: $data');
//       print('   Metadata: $extras');

//     case EnvelopeFailureClassification(:final errorMessage, :final errorCode):
//       print('❌ Failure encountered!');
//       print('   Error ($errorCode): $errorMessage');
//   }
// }

// Future<void> main() async {
//   print('--- DART API PATTERN MATCHING RUNTIME TEST ---\n');

//   final service = ApiService();

//   // Test the loading state
//   processResponse(EnvelopeLoading());

//   // Perform a live API request (JSONPlaceholder for demo)
//   print('\nFetching data from remote API...');
//   final result = await service.fetchData(
//     'https://jsonplaceholder.typicode.com/todos/1',
//   );

//   // Process the result using pattern matching
//   processResponse(result);

//   // Clean up
//   service.dispose();
//   print('\n--- TEST COMPLETE ---');
// }
