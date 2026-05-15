/**
 * tts_inject.js
 * Injected after page load to install the __focusHighlight / __focusClearHighlight
 * helpers when bionic_inject.js has NOT been run (i.e., bionic is off).
 * Also notifies Flutter of extracted text on the web platform via postMessage.
 */
(function () {
  var _highlights = [];

  window.__focusHighlight = function (sentenceText) {
    window.__focusClearHighlight();
    if (!sentenceText || sentenceText.length < 5) return;
    var query = sentenceText.substring(0, Math.min(40, sentenceText.length));
    var walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    var offset = 0;
    var combined = '';
    var nodes = [];
    var node;
    while ((node = walker.nextNode())) {
      combined += node.textContent;
      nodes.push({ node: node, start: offset });
      offset += node.textContent.length;
    }
    var matchIdx = combined.indexOf(query);
    if (matchIdx === -1) return;
    for (var i = 0; i < nodes.length; i++) {
      var item = nodes[i];
      if (item.start + item.node.textContent.length >= matchIdx) {
        var el = item.node.parentElement;
        if (el) {
          el.style.outline = '2px solid rgba(255,200,0,0.8)';
          el.style.backgroundColor = 'rgba(255, 220, 0, 0.25)';
          el.scrollIntoView({ behavior: 'smooth', block: 'center' });
          _highlights.push(el);
        }
        break;
      }
    }
  };

  window.__focusClearHighlight = function () {
    _highlights.forEach(function (el) {
      el.style.outline = '';
      el.style.backgroundColor = '';
    });
    _highlights = [];
  };

  // For the web iframe renderer: post extracted text back to Flutter
  if (window.parent !== window) {
    try {
      var reader = typeof Readability !== 'undefined'
        ? new Readability(document.cloneNode(true)).parse()
        : null;
      var text = reader ? reader.textContent : document.body.innerText;
      window.parent.postMessage({ type: 'text_extracted', text: text }, '*');
    } catch (e) {
      window.parent.postMessage(
        { type: 'text_extracted', text: document.body.innerText }, '*');
    }
  }
})();
