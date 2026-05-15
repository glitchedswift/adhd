/**
 * Readability.js — Article extractor
 * Functional stub. Production: copy the official Mozilla Readability build:
 *   https://github.com/mozilla/readability
 *   npm install @mozilla/readability
 *   cp node_modules/@mozilla/readability/Readability.js assets/js/readability.js
 *
 * This implementation covers the API surface used by Focus.
 */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) {
    module.exports = factory();
  } else {
    root.Readability = factory();
  }
}(typeof globalThis !== 'undefined' ? globalThis : this, function () {

  var UNLIKELY_CANDIDATES = /banner|breadcrumbs|combx|comment|community|cover-wrap|disqus|extra|footer|gdpr|header|legends|menu|related|remark|replies|rss|shoutbox|sidebar|skyscraper|social|sponsor|supplemental|ad-break|agegate|pagination|pager|popup|yom-remote/i;
  var MAYBE_CANDIDATES = /and|article|body|column|content|main|shadow/i;

  function Readability(doc) {
    this._doc = doc;
    this._articleTitle = null;
    this._articleContent = null;
  }

  Readability.prototype = {
    parse: function () {
      var doc = this._doc;
      var title = this._getTitle(doc);
      var content = this._getContent(doc);
      if (!content) return null;
      return {
        title: title,
        content: content.innerHTML,
        textContent: content.textContent,
        length: content.textContent.length,
      };
    },

    _getTitle: function (doc) {
      var title = doc.title || '';
      var h1s = doc.querySelectorAll('h1');
      if (h1s.length === 1) title = h1s[0].textContent;
      return title.trim();
    },

    _getContent: function (doc) {
      // Score paragraphs
      var candidates = [];
      var allParagraphs = doc.querySelectorAll('p, td, pre');

      allParagraphs.forEach(function (p) {
        var parent = p.parentElement;
        if (!parent) return;
        var text = p.textContent.trim();
        if (text.length < 25) return;

        // Score
        var score = 1 + Math.min(Math.floor(text.length / 100), 3);
        var existing = candidates.find(function (c) { return c.el === parent; });
        if (existing) {
          existing.score += score;
        } else {
          candidates.push({ el: parent, score: score });
        }
      });

      if (candidates.length === 0) {
        // Fallback: return the body
        return doc.body;
      }

      // Pick top candidate
      candidates.sort(function (a, b) { return b.score - a.score; });
      var top = candidates[0].el;

      // Clean siblings with low scores
      var wrapper = doc.createElement('div');
      wrapper.appendChild(top.cloneNode(true));
      return wrapper;
    },
  };

  return Readability;
}));
