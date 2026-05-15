import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;
import 'package:http/http.dart' as http;

import 'model_store.dart';

/// Web model store backed by IndexedDB.
///
/// Note: for the Kokoro web TTS engine, the actual ONNX weights are fetched
/// and cached inside the Web Worker by Transformers.js (which uses the browser
/// Cache API).  This store is used to track whether the initial download has
/// completed so the UI can show the correct status.
class PlatformModelStore implements ModelStore {
  static const _dbName = 'focus_models';
  static const _storeName = 'models';
  static const _version = 1;

  Future<web.IDBDatabase> _openDb() {
    final completer = Completer<web.IDBDatabase>();
    final request = web.window.indexedDB.open(_dbName, _version);

    request.onupgradeneeded = (web.IDBVersionChangeEvent e) {
      final db =
          (e.target as web.IDBOpenDBRequest).result as web.IDBDatabase;
      if (!db.objectStoreNames.contains(_storeName)) {
        db.createObjectStore(_storeName);
      }
    }.toJS;

    request.onsuccess = (web.Event _) {
      completer.complete(request.result as web.IDBDatabase);
    }.toJS;

    request.onerror = (web.Event _) {
      completer.completeError('IndexedDB open failed');
    }.toJS;

    return completer.future;
  }

  Future<T?> _idbGet<T>(String key) async {
    final db = await _openDb();
    final completer = Completer<T?>();
    final tx = db.transaction(_storeName.toJS, 'readonly');
    final store = tx.objectStore(_storeName);
    final req = store.get(key.toJS);

    req.onsuccess = (web.Event _) {
      final result = req.result;
      completer.complete(result == null ? null : result as T);
    }.toJS;

    req.onerror = (web.Event _) => completer.complete(null).toJS;

    return completer.future;
  }

  Future<void> _idbPut(String key, JSAny value) async {
    final db = await _openDb();
    final completer = Completer<void>();
    final tx = db.transaction(_storeName.toJS, 'readwrite');
    final store = tx.objectStore(_storeName);
    final req = store.put(value, key.toJS);

    req.onsuccess = (web.Event _) => completer.complete().toJS;
    req.onerror = (web.Event _) =>
        completer.completeError('IDB put failed').toJS;

    return completer.future;
  }

  Future<void> _idbDelete(String key) async {
    final db = await _openDb();
    final completer = Completer<void>();
    final tx = db.transaction(_storeName.toJS, 'readwrite');
    final store = tx.objectStore(_storeName);
    final req = store.delete(key.toJS);

    req.onsuccess = (web.Event _) => completer.complete().toJS;
    req.onerror = (web.Event _) =>
        completer.completeError('IDB delete failed').toJS;

    return completer.future;
  }

  // ── ModelStore interface ──────────────────────────────────────────────────

  @override
  Future<bool> exists(String modelId) async {
    try {
      final val = await _idbGet<JSAny>('$modelId:ready');
      return val != null;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> localPath(String modelId) async => modelId;

  @override
  Future<void> download(
    String modelId,
    String url,
    void Function(double) onProgress,
  ) async {
    final client = http.Client();
    try {
      final response =
          await client.send(http.Request('GET', Uri.parse(url)));
      final total = response.contentLength ?? 0;
      var received = 0;
      final chunks = <int>[];

      await for (final chunk in response.stream) {
        chunks.addAll(chunk);
        received += chunk.length;
        if (total > 0) onProgress(received / total);
      }

      final buffer = Uint8List.fromList(chunks);
      await _idbPut(modelId, buffer.buffer.toJS);
      // Mark as ready
      await _idbPut('$modelId:ready', true.toJS);
    } finally {
      client.close();
    }
  }

  @override
  Future<void> delete(String modelId) async {
    await _idbDelete(modelId);
    await _idbDelete('$modelId:ready');
  }
}
