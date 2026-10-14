import 'package:flutter/material.dart';

import 'features/home/presentation/home/home_page.dart';

/// Demo app for `package:api_kit` usage on a normal [Dio] client.
final class ApiKitExampleApp extends StatelessWidget {
  /// Creates the example app.
  const ApiKitExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: ExampleHomePage(),
    );
  }
}
