import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:just_audio/just_audio.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'tts_engine.dart';
import 'model_store_mobile.dart';

const _modelId = 'kokoro-82m-int8';
const _modelUrl =
    'https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/'
    'sherpa-onnx-kokoro-multi-lang-v1_1-int8.tar.bz2';

/// Message types exchanged with the TTS isolate.
sealed class _IsolateMsg {}

class _SpeakMsg extends _IsolateMsg {
  final List<String> sentences;
  final int fromIndex;
  final double speed;
  final int speakerId;
  final String modelPath;
  final SendPort replyPort;

  _SpeakMsg({
    required this.sentences,
    required this.fromIndex,
    required this.speed,
    required this.speakerId,
    required this.modelPath,
    required this.replyPort,
  });
}

class _StopMsg extends _IsolateMsg {}

class _AudioChunk {
  final Uint8List wav;
  final int sentenceIndex;
  _AudioChunk(this.wav, this.sentenceIndex);
}

class _Done {
  const _Done();
}

/// Long-lived isolate that runs sherpa-onnx inference off the UI thread.
void _ttsIsolate(SendPort replyPort) {
  final receive = ReceivePort();
  replyPort.send(receive.sendPort);

  sherpa.OfflineTts? tts;

  receive.listen((msg) async {
    if (msg is _SpeakMsg) {
      tts ??= _buildTts(msg.modelPath);
      if (tts == null) {
        msg.replyPort.send(const _Done());
        return;
      }
      for (var i = msg.fromIndex; i < msg.sentences.length; i++) {
        final audio = tts!.generate(
          text: msg.sentences[i],
          sid: msg.speakerId,
          speed: msg.speed,
        );
        msg.replyPort.send(
            _AudioChunk(_pcmToWav(audio.samples, audio.sampleRate), i));
      }
      msg.replyPort.send(const _Done());
    } else if (msg is _StopMsg) {
      // Handled by main isolate stopping consumption
    }
  });
}

sherpa.OfflineTts? _buildTts(String modelPath) {
  try {
    final config = sherpa.OfflineTtsConfig(
      model: sherpa.OfflineTtsModelConfig(
        kokoro: sherpa.OfflineTtsKokoroModelConfig(
          model: '$modelPath/model.onnx',
          voices: '$modelPath/voices.bin',
          tokens: '$modelPath/tokens.txt',
          dataDir: '$modelPath/espeak-ng-data',
        ),
        numThreads: 2,
        debug: false,
        provider: 'cpu',
      ),
      maxNumSentences: 1,
    );
    return sherpa.OfflineTts(config);
  } catch (_) {
    return null;
  }
}

/// Encode float32 PCM samples as a minimal WAV file.
Uint8List _pcmToWav(List<double> samples, int sampleRate) {
  const int bitsPerSample = 16;
  const int numChannels = 1;
  final int dataSize = samples.length * 2;
  final buffer = ByteData(44 + dataSize);

  // RIFF header
  buffer.setUint8(0, 0x52); // R
  buffer.setUint8(1, 0x49); // I
  buffer.setUint8(2, 0x46); // F
  buffer.setUint8(3, 0x46); // F
  buffer.setUint32(4, 36 + dataSize, Endian.little);
  buffer.setUint8(8, 0x57); // W
  buffer.setUint8(9, 0x41); // A
  buffer.setUint8(10, 0x56); // V
  buffer.setUint8(11, 0x45); // E
  // fmt chunk
  buffer.setUint8(12, 0x66); // f
  buffer.setUint8(13, 0x6D); // m
  buffer.setUint8(14, 0x74); // t
  buffer.setUint8(15, 0x20); // space
  buffer.setUint32(16, 16, Endian.little); // chunk size
  buffer.setUint16(20, 1, Endian.little); // PCM
  buffer.setUint16(22, numChannels, Endian.little);
  buffer.setUint32(24, sampleRate, Endian.little);
  buffer.setUint32(28, sampleRate * numChannels * bitsPerSample ~/ 8, Endian.little);
  buffer.setUint16(32, numChannels * bitsPerSample ~/ 8, Endian.little);
  buffer.setUint16(34, bitsPerSample, Endian.little);
  // data chunk
  buffer.setUint8(36, 0x64); // d
  buffer.setUint8(37, 0x61); // a
  buffer.setUint8(38, 0x74); // t
  buffer.setUint8(39, 0x61); // a
  buffer.setUint32(40, dataSize, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final s = (samples[i] * 32767.0).clamp(-32768, 32767).toInt();
    buffer.setInt16(44 + i * 2, s, Endian.little);
  }
  return buffer.buffer.asUint8List();
}

// ---------------------------------------------------------------------------

class PlatformTtsEngine implements TtsEngine {
  final _statusController = StreamController<TtsStatus>.broadcast();
  final _sentenceIndexController = StreamController<int>.broadcast();

  TtsStatus _status = TtsStatus.unavailable;

  Isolate? _isolate;
  SendPort? _isolateSendPort;
  final _player = AudioPlayer();
  final _store = PlatformModelStore();

  bool _stopRequested = false;

  @override
  Stream<TtsStatus> get status => _statusController.stream;

  @override
  Stream<int> get activeSentenceIndex => _sentenceIndexController.stream;

  void _emit(TtsStatus s) {
    _status = s;
    _statusController.add(s);
  }

  @override
  Future<void> init() async {
    _emit(TtsStatus.unavailable);
    try {
      if (!await _store.exists(_modelId)) {
        _emit(TtsStatus.downloading);
        // Progress is reported through a separate stream/notifier consumed
        // by ModelDownloadModal — see model_download_notifier.dart
        await _store.download(_modelId, _modelUrl, (_) {});
      }

      final receive = ReceivePort();
      _isolate = await Isolate.spawn(_ttsIsolate, receive.sendPort);
      _isolateSendPort = await receive.first as SendPort;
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

    final modelPath = await _store.localPath(_modelId);
    final receive = ReceivePort();

    // Each speak call gets its own reply port so responses don't interleave.
    _isolateSendPort!.send(_SpeakMsg(
      sentences: sentences,
      fromIndex: fromIndex,
      speed: speed,
      speakerId: speakerId,
      modelPath: modelPath,
      replyPort: receive.sendPort,
    ));

    // Maintain a pre-buffer queue of 3 chunks
    final queue = <_AudioChunk>[];

    try {
      await for (final msg in receive) {
        if (_stopRequested) break;
        if (msg is _AudioChunk) {
          queue.add(msg);
          if (queue.length >= 3 ||
              msg.sentenceIndex == sentences.length - 1) {
            await _playQueue(queue);
            queue.clear();
          }
        } else if (msg is _Done) {
          if (queue.isNotEmpty) await _playQueue(queue);
          break;
        }
      }
    } finally {
      receive.close();
    }

    if (!_stopRequested) _emit(TtsStatus.ready);
  }

  Future<void> _playQueue(List<_AudioChunk> chunks) async {
    for (final chunk in chunks) {
      if (_stopRequested) return;
      _sentenceIndexController.add(chunk.sentenceIndex);
      final source = _WavBytesAudioSource(chunk.wav);
      await _player.setAudioSource(source);
      await _player.play();
      await _player.playerStateStream
          .firstWhere((s) => s.processingState == ProcessingState.completed);
    }
  }

  @override
  Future<void> pause() async {
    if (_status == TtsStatus.playing) {
      await _player.pause();
      _emit(TtsStatus.paused);
    }
  }

  @override
  Future<void> resume() async {
    if (_status == TtsStatus.paused) {
      await _player.play();
      _emit(TtsStatus.playing);
    }
  }

  @override
  Future<void> stop() async {
    _stopRequested = true;
    await _player.stop();
    _emit(TtsStatus.ready);
  }

  @override
  void dispose() {
    _stopRequested = true;
    _player.dispose();
    _isolate?.kill(priority: Isolate.immediate);
    _statusController.close();
    _sentenceIndexController.close();
  }
}

/// [AudioSource] that streams WAV bytes from memory.
class _WavBytesAudioSource extends StreamAudioSource {
  final Uint8List _bytes;
  _WavBytesAudioSource(this._bytes);

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    start ??= 0;
    end ??= _bytes.length;
    return StreamAudioResponse(
      sourceLength: _bytes.length,
      contentLength: end - start,
      offset: start,
      stream: Stream.value(_bytes.sublist(start, end)),
      contentType: 'audio/wav',
    );
  }
}
