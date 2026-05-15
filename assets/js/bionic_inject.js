/**
 * bionic_inject.js
 * Injected into WebViews after text-vide.iife.js is already loaded.
 * Walks all text nodes in document.body and applies the bionic transform.
 */
(function () {
  if (typeof textVide !== 'function') {
    console.warn('Focus: text-vide not loaded — skipping bionic inject');
    return;
  }

  var SKIP_TAGS = new Set(['SCRIPT', 'STYLE', 'CODE', 'PRE', 'KBD', 'MATH',
                            'TEXTAREA', 'INPUT', 'B', 'STRONG']);

  function processNode(node) {
    if (node.nodeType === Node.TEXT_NODE) {
      var text = node.textContent;
      if (!text.trim()) return;
      var span = document.createElement('span');
      span.setAttribute('data-bionic', '1');
      span.innerHTML = textVide(text);
      node.parentNode.replaceChild(span, node);
    } else if (node.nodeType === Node.ELEMENT_NODE) {
      if (SKIP_TAGS.has(node.tagName)) return;
      // Snapshot childNodes first since we mutate in-place
      var children = Array.from(node.childNodes);
      children.forEach(processNode);
    }
  }

  processNode(document.body);

  // Sentence highlighting helpers installed for TTS coordination
  var _highlights = [];

  window.__focusHighlight = function (sentenceText) {
    window.__focusClearHighlight();
    var walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    var combined = '';
    var nodes = [];
    var node;
    while ((node = walker.nextNode())) {
      combined += node.textContent;
      nodes.push(node);
    }
    var idx = combined.indexOf(sentenceText.substring(0, 30));
    if (idx === -1) return;
    // Highlight the paragraph containing this text
    var offset = 0;
    for (var i = 0; i < nodes.length; i++) {
      offset += nodes[i].textContent.length;
      if (offset >= idx) {
        var el = nodes[i].parentElement;
        if (el) {
          el.style.backgroundColor = 'rgba(255, 220, 0, 0.35)';
          el.scrollIntoView({ behavior: 'smooth', block: 'center' });
          _highlights.push(el);
        }
        break;
      }
    }
  };

  window.__focusClearHighlight = function () {
    _highlights.forEach(function (el) {
      el.style.backgroundColor = '';
    });
    _highlights = [];
  };
})();
