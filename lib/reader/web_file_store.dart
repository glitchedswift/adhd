/// In-memory bytes store for files opened via file-picker on Web.
/// On mobile, files are addressed by path; on web, file-picker returns raw
/// bytes which we hold here keyed by document ID.
library;

import 'dart:typed_data';

final _store = <String, Uint8List>{};

void storeBytes(String docId, Uint8List bytes) {
  _store[docId] = bytes;
}

Uint8List? getBytes(String docId) => _store[docId];

void remove(String docId) => _store.remove(docId);
