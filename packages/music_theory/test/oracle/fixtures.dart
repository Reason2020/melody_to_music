import 'dart:convert';
import 'dart:io';

/// Loads a music21-generated fixture (see tools/theory_oracle).
List<Map<String, Object?>> loadCases(String fileName) {
  final file = File('test/fixtures/$fileName');
  final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
  return (json['cases']! as List<Object?>).cast<Map<String, Object?>>();
}
