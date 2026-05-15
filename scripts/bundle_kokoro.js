/**
 * bundle_kokoro.js
 *
 * Bundles kokoro-js into web/kokoro-js/index.js so the Web Worker can import
 * it without hitting a CDN at runtime.
 *
 * Run once before `flutter build web`:
 *   node scripts/bundle_kokoro.js
 *
 * Prerequisites:
 *   npm install kokoro-js esbuild --save-dev
 */

const esbuild = require('esbuild');
const path = require('path');
const fs = require('fs');

const outDir = path.resolve(__dirname, '../web/kokoro-js');
if (!fs.existsSync(outDir)) fs.mkdirSync(outDir, { recursive: true });

esbuild.build({
  entryPoints: [require.resolve('kokoro-js')],
  bundle: true,
  format: 'esm',
  outfile: path.join(outDir, 'index.js'),
  platform: 'browser',
  // ONNX runtime ships its own WASM files; leave them as external assets
  external: ['*.wasm'],
  metafile: true,
  logLevel: 'info',
}).then(result => {
  // Copy WASM files referenced by onnxruntime-web alongside the bundle
  const wasmSrc = path.resolve('node_modules/onnxruntime-web/dist');
  if (fs.existsSync(wasmSrc)) {
    const wasmFiles = fs.readdirSync(wasmSrc).filter(f => f.endsWith('.wasm'));
    wasmFiles.forEach(f => {
      fs.copyFileSync(path.join(wasmSrc, f), path.join(outDir, f));
      console.log('Copied', f);
    });
  }
  console.log('✓ kokoro-js bundled to web/kokoro-js/index.js');
}).catch(e => {
  console.error(e);
  process.exit(1);
});
