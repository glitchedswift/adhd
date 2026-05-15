/// Platform-agnostic model storage interface.
library;

abstract class ModelStore {
  Future<bool> exists(String modelId);

  /// Returns a usable path (mobile) or storage key (web) for the model.
  Future<String> localPath(String modelId);

  Future<void> download(
    String modelId,
    String url,
    void Function(double progress) onProgress,
  );

  Future<void> delete(String modelId);
}
