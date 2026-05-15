import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../models/reader_settings.dart';
import 'content_renderer.dart';
import 'sentence_splitter.dart';

class WebPageRenderer extends ContentRenderer {
  final String url;

  const WebPageRenderer({super.key, required this.url});

  @override
  WebPageRendererState createState() => WebPageRendererState();
}

class WebPageRendererState extends ContentRendererState<WebPageRenderer> {
  InAppWebViewController? _webController;
  bool _bionicEnabled = false;
  String _extractedText = '';
  List<String> _sentences = [];

  // ── ContentRendererState ──────────────────────────────────────────────────

  @override
  void applyBionic(bool enabled) {
    _bionicEnabled = enabled;
    if (enabled) {
      _injectBionic();
    } else {
      _webController?.reload();
    }
  }

  @override
  void setFontSize(double size) {
    _webController?.injectJavascriptFileFromAsset(
      assetFilePath: 'assets/js/tts_inject.js',
    );
    _webController?.evaluateJavascript(
      source: 'document.body.style.fontSize = "${size}px";',
    );
  }

  @override
  void setTheme(ReaderTheme theme) {
    final bg = _colorToHex(theme.background);
    final fg = _colorToHex(theme.foreground);
    _webController?.evaluateJavascript(
      source: '''
        document.body.style.backgroundColor = "$bg";
        document.body.style.color = "$fg";
      ''',
    );
  }

  @override
  List<String> extractSentences() => _sentences;

  @override
  void highlightSentence(int index) {
    if (index < 0 || index >= _sentences.length) return;
    final escaped = _sentences[index]
        .replaceAll('\\', '\\\\')
        .replaceAll("'", "\\'");
    _webController?.evaluateJavascript(
      source:
          "window.__focusHighlight && window.__focusHighlight('$escaped');",
    );
  }

  @override
  void clearHighlight() {
    _webController?.evaluateJavascript(
      source:
          "window.__focusClearHighlight && window.__focusClearHighlight();",
    );
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  Future<void> _injectReadability() async {
    final script =
        await rootBundle.loadString('assets/js/readability.js');
    await _webController?.evaluateJavascript(source: script);

    final result = await _webController?.evaluateJavascript(
      source: '''
        (function() {
          try {
            var reader = new Readability(document.cloneNode(true));
            var article = reader.parse();
            return article ? article.textContent : document.body.innerText;
          } catch(e) {
            return document.body.innerText;
          }
        })()
      ''',
    );
    _extractedText = result?.toString() ?? '';
    _sentences = splitSentences(_extractedText);
  }

  Future<void> _injectBionic() async {
    final textVide =
        await rootBundle.loadString('assets/js/text-vide.iife.js');
    final inject =
        await rootBundle.loadString('assets/js/bionic_inject.js');
    await _webController?.evaluateJavascript(source: textVide);
    await _webController?.evaluateJavascript(source: inject);
  }

  Future<void> _injectTtsHelpers() async {
    final script = await rootBundle.loadString('assets/js/tts_inject.js');
    await _webController?.evaluateJavascript(source: script);
  }

  String _colorToHex(Color c) =>
      '#${c.red.toRadixString(16).padLeft(2, '0')}'
      '${c.green.toRadixString(16).padLeft(2, '0')}'
      '${c.blue.toRadixString(16).padLeft(2, '0')}';

  // ── Widget build ──────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return InAppWebView(
      initialUrlRequest: URLRequest(url: WebUri(widget.url)),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
      ),
      onWebViewCreated: (controller) => _webController = controller,
      onLoadStop: (controller, url) async {
        await _injectReadability();
        await _injectTtsHelpers();
        if (_bionicEnabled) await _injectBionic();
      },
    );
  }
}
