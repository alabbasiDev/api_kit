import 'dart:convert';
import 'dart:io';

/// Loads a JSON object fixture from `test/fixtures/[name]`.
Map<String, Object?> loadFixtureObject(String name) {
  final String raw = File('test/fixtures/$name').readAsStringSync();
  final Object? decoded = jsonDecode(raw);
  if (decoded is! Map) {
    throw FormatException('Fixture "$name" is not a JSON object');
  }
  return <String, Object?>{
    for (final MapEntry<dynamic, dynamic> entry in decoded.entries)
      entry.key.toString(): entry.value,
  };
}
