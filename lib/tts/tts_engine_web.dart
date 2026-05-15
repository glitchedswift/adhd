import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;

import 'tts_engine.dart';

// ---------------------------------------------------------------------------
// JS interop types for Worker messaging
// ---------------------------------------------------------------------------

extension type _WorkerMessage._(JSObject _) implements JSObject {
  external String get type;
  external String get id;
  external JSAny? get payload;
}

/// Wraps kokoro-worker.js (served from /kokoro-worker.js) behind the
/// [TtsEngine] interface.  The worker owns the Kokoro ONNX model instance;
/// Dart sends typed messages and receives audio chunks.
class PlatformTtsEngine implements TtsEngine {
  final _statusController = StreamController<TtsStatus>.broadcast();
  final _sentenceController = StreamController<int>.broadcast();

  web.Worker? _worker;
  int _msgCounter = 0;
  TtsStatus _status = TtsStatus.unavailable;

  bool _stopRequested = false;

  String _nextId() => 'msg_${_msgCounter++}';

  void _emit(TtsStatus s) {
    _status = s;
    _statusController.add(s);
  }

  @override
  Stream<TtsStatus> get status => _statusController.stream;

  @override
  Stream<int> get activeSentenceIndex => _sentenceController.stream;

  @override
  Future<void> init() async {
    _emit(TtsStatus.unavailable);
    try {
      _worker = web.Worker('kokoro-worker.js');

      final id = _nextId();
      final completer = Completer<void>();

      _worker!.onmessage = (web.MessageEvent e) {
        final data = e.data as _WorkerMessage;
        if (data.type == 'ready' && data.id == id) {
          completer.complete();
        } else if (data.type == 'error' && data.id == id) {
          completer.completeError('Worker init error');
        }
      }.toJS;

      _worker!.postMessage(
        {'type': 'init', 'id': id}.jsify()!,
      );

      await completer.future.timeout(const Duration(seconds: 60));
      _emit(TtsStatus.ready);
    } catch (_) {
      _emit(TtsStatus.unavailable);
    }
  }

  @override
  Future<void> speak(
    List<String> sentences, {
    int fromIndex = 0,
    double speed = 1.0,
    int speakerId = 0,
  }) async {
    if (_status != TtsStatus.ready && _status != TtsStatus.paused) return;
    _stopRequested = false;
    _emit(TtsStatus.playing);

    // Build an AudioContext once for the session
    final ctx = web.AudioContext();

    for (var i = fromIndex; i < sentences.length; i++) {
      if (_stopRequested) break;

      _sentenceController.add(i);
      await _speakOne(ctx, sentences[i], speed, speakerId);
    }

    if (!_stopRequested) _emit(TtsStatus.ready);
    await ctx.close();
  }

  Future<void> _speakOne(
    web.AudioContext ctx,
    String text,
    double speed,
    int speakerId,
  ) async {
    final id = _nextId();
    final completer = Completer<void>();
    final audioChunks = <JSArrayBuffer>[];

    late final JSFunction handler;
    handler = (web.MessageEvent e) {
      final data = e.data as _WorkerMessage;
      if (data.id != id) return;
      if (data.type == 'audio_chunk') {
        audioChunks.add(data.payload as JSArrayBuffer);
      } else if (data.type == 'done') {
        completer.complete();
        _worker!.removeEventListener('message', handler);
      } else if (data.type == 'error') {
        completer.completeError('TTS error');
        _worker!.removeEventListener('message', handler);
      }
    }.toJS;

    _worker!.addEventListener('message', handler);
    _worker!.postMessage(
      {
        'type': 'speak',
        'id': id,
        'payload': {'text': text, 'speakerId': speakerId, 'speed': speed},
      }.jsify()!,
    );

    await completer.future;

    // Play all chunks sequentially via Web Audio API
    for (final buffer in audioChunks) {
      if (_stopRequested) break;
      final decoded = await ctx.decodeAudioData(buffer).toDart;
      final source = ctx.createBufferSource();
      source.buffer = decoded;
      source.connect(ctx.destination);

      final endCompleter = Completer<void>();
      source.onended =
          ((web.Event _) => endCompleter.complete()).toJS;
      source.start();
      await endCompleter.future;
    }
  }

  @override
  Future<void> pause() async {
    // Web Audio doesn't have a global pause; we set the flag
    _stopRequested = true;
    _emit(TtsStatus.paused);
  }

  @override
  Future<void> resume() async {
    _stopRequested = false;
    _emit(TtsStatus.playing);
  }

  @override
  Future<void> stop() async {
    _stopRequested = true;
    _emit(TtsStatus.ready);
  }

  @override
  void dispose() {
    _stopRequested = true;
    _worker?.terminate();
    _statusController.close();
    _sentenceController.close();
  }
}
