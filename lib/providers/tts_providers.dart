import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../tts/tts_engine.dart';
import '../tts/tts_engine_impl.dart';
import '../tts/model_store.dart';
import '../tts/model_store_impl.dart';

/// Platform-resolved TTS engine (conditional import picks the implementation).
final ttsEngineProvider = Provider<TtsEngine>((ref) => PlatformTtsEngine());

/// Platform-resolved model store.
final modelStoreProvider = Provider<ModelStore>((ref) => PlatformModelStore());

/// Download progress for the TTS model (0.0–1.0, or null when idle).
class ModelDownloadNotifier extends StateNotifier<double?> {
  ModelDownloadNotifier() : super(null);

  void report(double progress) => state = progress;
  void done() => state = null;
  void reset() => state = null;
}

final modelDownloadProvider =
    StateNotifierProvider<ModelDownloadNotifier, double?>(
        (_) => ModelDownloadNotifier());

/// Current TTS status as a stream.
final ttsStatusProvider = StreamProvider<TtsStatus>((ref) {
  final engine = ref.watch(ttsEngineProvider);
  return engine.status;
});

/// Currently spoken sentence index.
final ttsSentenceIndexProvider = StreamProvider<int>((ref) {
  final engine = ref.watch(ttsEngineProvider);
  return engine.activeSentenceIndex;
});
