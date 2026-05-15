import 'package:flutter/foundation.dart';

/// Persisted per-document reading position.
@immutable
class ReadingPosition {
  /// EPUB CFI string, PDF page index as string, or scroll offset for web.
  final String value;
  final DateTime savedAt;

  const ReadingPosition({required this.value, required this.savedAt});

  Map<String, dynamic> toJson() => {
        'value': value,
        'savedAt': savedAt.toIso8601String(),
      };

  factory ReadingPosition.fromJson(Map<String, dynamic> json) =>
      ReadingPosition(
        value: json['value'] as String,
        savedAt: DateTime.parse(json['savedAt'] as String),
      );
}
