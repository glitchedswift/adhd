/**
 * text-vide — Bionic Reading transform
 * Functional IIFE bundle. Production: replace with the official
 * npm package output: `npx esbuild node_modules/text-vide/dist/index.js
 *   --bundle --format=iife --global-name=textVideLib --outfile=text-vide.iife.js`
 *
 * API: textVide(str) → HTML string with <b> around first ~40% of each word.
 */
var textVideLib = (function () {
  'use strict';

  /**
   * @param {string} text
   * @returns {string} HTML with bold fixation points
   */
  function textVide(text) {
    if (!text) return text;
    return text.replace(/\S+/g, function (word) {
      // Strip leading/trailing punctuation for length calculation
      var core = word.replace(/^[^a-zA-Z0-9À-ÿ]+|[^a-zA-Z0-9À-ÿ]+$/g, '');
      if (!core) return word;
      var n = Math.ceil(core.length * 0.4);
      n = Math.max(1, Math.min(n, core.length - 1));
      var pre = word.indexOf(core[0]);
      var bold = word.slice(0, pre + n);
      var rest = word.slice(pre + n);
      return '<b>' + bold + '</b>' + rest;
    });
  }

  return { textVide: textVide };
})();

// Also export as a bare function for convenience
var textVide = textVideLib.textVide;
