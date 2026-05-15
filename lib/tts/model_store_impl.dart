/// Conditional export: resolves to the correct [ModelStore] implementation
/// at compile time without importing platform libraries into the wrong target.
library;

export 'model_store_mobile.dart'
    if (dart.library.js_interop) 'model_store_web.dart';
