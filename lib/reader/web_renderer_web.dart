// ignore: avoid_web_libraries_in_flutter
import 'dart:ui_web' as ui;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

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
  late final String _viewType;
  web.HTMLIFrameElement? _iframe;
  List<String> _sentences = [];

  @override
  void initState() {
    super.initState();
    _viewType = 'focus-iframe-${widget.url.hashCode}';

    _iframe = web.HTMLIFrameElement()
      ..src = widget.url
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.border = 'none';

    ui.platformViewRegistry.registerViewFactory(
      _viewType,
      (int id) => _iframe!,
    );

    web.window.addEventListener('message', _onMessage.toJS);
  }

  void _onMessage(web.MessageEvent e) {
    if (e.data == null) return;
    final data = e.data.dartify() as Map?;
    if (data == null) return;
    if (data['type'] == 'text_extracted') {
      final text = data['text'] as String? ?? '';
      _sentences = splitSentences(text);
    }
  }

  void _postMessage(Map<String, dynamic> msg) {
    _iframe?.contentWindow?.postMessage(msg.jsify()!, '*'.toJS);
  }

  // ── ContentRendererState ──────────────────────────────────────────────────

  @override
  void applyBionic(bool enabled) =>
      _postMessage({'type': 'bionic', 'enabled': enabled});

  @override
  void setFontSize(double size) =>
      _postMessage({'type': 'fontSize', 'size': size});

  @override
  void setTheme(ReaderTheme theme) => _postMessage({
        'type': 'theme',
        'background': _colorToHex(theme.background),
        'foreground': _colorToHex(theme.foreground),
      });

  @override
  List<String> extractSentences() => _sentences;

  @override
  void highlightSentence(int index) =>
      _postMessage({'type': 'highlight', 'index': index});

  @override
  void clearHighlight() => _postMessage({'type': 'clearHighlight'});

  String _colorToHex(Color c) =>
      '#${c.red.toRadixString(16).padLeft(2, '0')}'
      '${c.green.toRadixString(16).padLeft(2, '0')}'
      '${c.blue.toRadixString(16).padLeft(2, '0')}';

  // ── Widget build ──────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }

  @override
  void dispose() {
    web.window.removeEventListener('message', _onMessage.toJS);
    super.dispose();
  }
}
