/// Platform-agnostic TTS engine interface.
/// All feature code depends only on this; never on concrete implementations.
library;

enum TtsStatus { unavailable, downloading, ready, playing, paused }

abstract class TtsEngine {
  /// Emits the current engine status.
  Stream<TtsStatus> get status;

  /// Emits the 0-based index of the sentence currently being spoken.
  Stream<int> get activeSentenceIndex;

  /// Checks model presence; triggers download if needed; resolves when ready.
  /// On any failure, emits [TtsStatus.unavailable] and does not throw.
  Future<void> init();

  /// Speaks [sentences] starting at [fromIndex] with the given [speed] and [speakerId].
  Future<void> speak(
    List<String> sentences, {
    int fromIndex = 0,
    double speed = 1.0,
    int speakerId = 0,
  });

  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  void dispose();
}
