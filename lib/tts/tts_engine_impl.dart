/// Conditional export: resolves to the correct [TtsEngine] implementation
/// at compile time.
library;

export 'tts_engine_mobile.dart'
    if (dart.library.js_interop) 'tts_engine_web.dart';
