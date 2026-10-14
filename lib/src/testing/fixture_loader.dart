import 'dart:convert';
import 'dart:io';

/// Loads JSON fixtures for offline / CI envelope tests.
abstract final class FixtureLoader {
  /// Prevents instantiation.
  const FixtureLoader._();

  /// Reads [path] and decodes JSON into Dart objects.
  static Future<Object?> loadJson(String path) async {
    final File file = File(path);
    final String raw = await file.readAsString();
    return jsonDecode(raw);
  }

  /// Synchronously reads [path] and decodes JSON.
  static Object? loadJsonSync(String path) {
    final File file = File(path);
    final String raw = file.readAsStringSync();
    return jsonDecode(raw);
  }
}
