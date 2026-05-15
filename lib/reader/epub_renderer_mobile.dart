import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_epub_viewer/flutter_epub_viewer.dart';

import '../models/reader_settings.dart';
import 'content_renderer.dart';
import 'sentence_splitter.dart';

class EpubRenderer extends ContentRenderer {
  final String filePath;
  final String? initialCfi;

  const EpubRenderer({
    super.key,
    required this.filePath,
    this.initialCfi,
  });

  @override
  EpubRendererState createState() => EpubRendererState();
}

class EpubRendererState extends ContentRendererState<EpubRenderer> {
  late final EpubController _controller;
  bool _bionicEnabled = false;
  String _cachedText = '';
  int _highlightedIndex = -1;
  List<String> _sentences = [];

  @override
  void initState() {
    super.initState();
    _controller = EpubController();
  }

  // ── ContentRendererState ──────────────────────────────────────────────────

  @override
  void applyBionic(bool enabled) {
    _bionicEnabled = enabled;
    if (enabled) {
      _injectBionic();
    } else {
      _controller.reloadPage();
    }
  }

  @override
  void setFontSize(double size) {
    _controller.setFontSize(fontSize: size.toInt());
  }

  @override
  void setTheme(ReaderTheme theme) {
    _controller.setTheme(
      background: theme.background.value.toRadixString(16).padLeft(8, '0'),
      foreground: theme.foreground.value.toRadixString(16).padLeft(8, '0'),
    );
  }

  @override
  List<String> extractSentences() {
    if (_cachedText.isEmpty) return [];
    _sentences = splitSentences(_cachedText);
    return _sentences;
  }

  @override
  void highlightSentence(int index) {
    if (index < 0 || index >= _sentences.length) return;
    _highlightedIndex = index;
    final escaped = _sentences[index]
        .replaceAll('\\', '\\\\')
        .replaceAll("'", "\\'");
    _controller.injectJavascript(
      script: "window.__focusHighlight && window.__focusHighlight('$escaped');",
    );
  }

  @override
  void clearHighlight() {
    _highlightedIndex = -1;
    _controller.injectJavascript(
      script: "window.__focusClearHighlight && window.__focusClearHighlight();",
    );
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  Future<void> _injectBionic() async {
    final textVide = await rootBundle.loadString('assets/js/text-vide.iife.js');
    final inject = await rootBundle.loadString('assets/js/bionic_inject.js');
    await _controller.injectJavascript(script: textVide);
    await _controller.injectJavascript(script: inject);
  }

  Future<void> _injectTtsHelpers() async {
    final script = await rootBundle.loadString('assets/js/tts_inject.js');
    await _controller.injectJavascript(script: script);
    // Extract all body text for sentence splitting
    final result = await _controller.injectJavascript(
      script: 'document.body ? document.body.innerText : ""',
    );
    _cachedText = result?.toString() ?? '';
    _sentences = splitSentences(_cachedText);
  }

  // ── Widget build ──────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return EpubViewer(
      epubSource: EpubSource.fromFile(widget.filePath),
      epubController: _controller,
      initialCfi: widget.initialCfi,
      onEpubLoaded: () async {
        await _injectTtsHelpers();
        if (_bionicEnabled) await _injectBionic();
      },
      onRelocated: (location) {
        // Persist CFI via provider (handled in ReaderScreen)
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
