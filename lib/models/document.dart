import 'package:flutter/foundation.dart';

enum DocumentType { epub, pdf, webpage }

@immutable
class Document {
  final String id; // sha256 of path/url
  final String title;
  final DocumentType type;
  final String source; // file path or URL
  final DateTime lastOpened;

  const Document({
    required this.id,
    required this.title,
    required this.type,
    required this.source,
    required this.lastOpened,
  });

  Document copyWith({
    String? id,
    String? title,
    DocumentType? type,
    String? source,
    DateTime? lastOpened,
  }) {
    return Document(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      source: source ?? this.source,
      lastOpened: lastOpened ?? this.lastOpened,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'type': type.index,
        'source': source,
        'lastOpened': lastOpened.toIso8601String(),
      };

  factory Document.fromJson(Map<String, dynamic> json) => Document(
        id: json['id'] as String,
        title: json['title'] as String,
        type: DocumentType.values[json['type'] as int],
        source: json['source'] as String,
        lastOpened: DateTime.parse(json['lastOpened'] as String),
      );
}
