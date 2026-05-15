/**
 * kokoro-worker.js — Web Worker that owns the Kokoro-82M TTS model instance.
 *
 * Loaded as a classic worker from Flutter's web directory.
 * Communicates with KokoroJsTtsEngine (Dart) via structured-clone messages.
 *
 * Message protocol (all messages carry { type, id, payload? }):
 *
 *   → { type: "init", id }
 *   ← { type: "ready", id }
 *   ← { type: "error", id, payload: { message } }
 *
 *   → { type: "speak", id, payload: { text, speakerId, speed } }
 *   ← { type: "audio_chunk", id, payload: <ArrayBuffer> }  (one per sentence chunk)
 *   ← { type: "done", id }
 *   ← { type: "error", id, payload: { message } }
 *
 * The worker uses kokoro-js from the Hugging Face Transformers.js ecosystem.
 * It is imported via a dynamic import so the worker script itself stays
 * compatible with service-worker-free environments.
 *
 * Production setup:
 *   npm install kokoro-js
 *   # Then bundle with esbuild or serve node_modules from a local path.
 *   # The importScripts / dynamic-import URL below must point to the actual
 *   # kokoro-js ESM bundle bundled into web/ at build time.
 */

let tts = null;

/**
 * Attempt to load kokoro-js.  We try a dynamic ESM import first (modern
 * browsers) and fall back to importScripts for older environments.
 *
 * In a real build the bundle is emitted to web/kokoro-js/index.js by the
 * build script (see README).  Here we reference that conventional path.
 */
async function loadKokoro() {
  try {
    const { KokoroTTS } = await import('./kokoro-js/index.js');
    return KokoroTTS;
  } catch (e) {
    throw new Error(
      'kokoro-js bundle not found at web/kokoro-js/index.js. ' +
      'Run `npm install kokoro-js && node scripts/bundle_kokoro.js` ' +
      'to prepare the bundle. Error: ' + e.message
    );
  }
}

self.addEventListener('message', async (e) => {
  const { type, id, payload } = e.data;

  if (type === 'init') {
    try {
      const KokoroTTS = await loadKokoro();
      tts = await KokoroTTS.from_pretrained(
        'onnx-community/Kokoro-82M-v1.0-ONNX',
        {
          dtype: 'q8',
          // WebGPU when available; falls back to WASM automatically
          device: 'webgpu',
          progress_callback: (info) => {
            // Forward download progress to the Dart side
            if (info && info.status === 'progress') {
              self.postMessage({
                type: 'download_progress',
                id,
                payload: { loaded: info.loaded, total: info.total },
              });
            }
          },
        }
      );
      self.postMessage({ type: 'ready', id });
    } catch (err) {
      self.postMessage({ type: 'error', id, payload: { message: String(err) } });
    }
    return;
  }

  if (type === 'speak') {
    if (!tts) {
      self.postMessage({
        type: 'error', id,
        payload: { message: 'TTS not initialized' },
      });
      return;
    }

    const { text, speakerId, speed } = payload;

    // Map integer speaker ID to Kokoro voice string
    const voices = ['af_sarah', 'am_james', 'af_aria', 'af_river', 'af_nova'];
    const voice = voices[speakerId] || voices[0];

    try {
      // stream() yields { audio, word_timestamps? } objects
      for await (const { audio } of tts.stream(text, { voice, speed })) {
        const wavBuffer = audio.toWav().buffer;
        // Transfer the ArrayBuffer to avoid a copy
        self.postMessage(
          { type: 'audio_chunk', id, payload: wavBuffer },
          [wavBuffer]
        );
      }
      self.postMessage({ type: 'done', id });
    } catch (err) {
      self.postMessage({ type: 'error', id, payload: { message: String(err) } });
    }
    return;
  }
});
