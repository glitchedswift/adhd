import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../models/reader_settings.dart';
import 'bionic.dart';
import 'content_renderer.dart';
import 'sentence_splitter.dart';

class PdfRenderer extends ContentRenderer {
  final String filePath;
  final int initialPage;

  const PdfRenderer({
    super.key,
    required this.filePath,
    this.initialPage = 1,
  });

  @override
  PdfRendererState createState() => PdfRendererState();
}

class PdfRendererState extends ContentRendererState<PdfRenderer> {
  PdfControllerPinch? _controller;
  bool _bionicEnabled = false;
  double _fontSize = 18.0;
  ReaderTheme _theme = ReaderTheme.light;
  final Map<int, String> _pageText = {};
  List<String> _sentences = [];
  int _highlightedIndex = -1;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final doc = await PdfDocument.openFile(widget.filePath);
    setState(() {
      _controller = PdfControllerPinch(
        document: Future.value(doc),
        initialPage: widget.initialPage,
      );
      _currentPage = widget.initialPage;
    });
    await _extractAllText(doc);
  }

  Future<void> _extractAllText(PdfDocument doc) async {
    for (var i = 1; i <= doc.pagesCount; i++) {
      final page = await doc.getPage(i);
      final text = await page.getTextContent();
      _pageText[i] =
          text.items.map((item) => item.text).join(' ');
      await page.close();
    }
    _rebuildSentences();
  }

  void _rebuildSentences() {
    final combined = _pageText.entries
        .toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final allText = combined.map((e) => e.value).join(' ');
    _sentences = splitSentences(allText);
    setState(() {});
  }

  // ── ContentRendererState ──────────────────────────────────────────────────

  @override
  void applyBionic(bool enabled) => setState(() => _bionicEnabled = enabled);

  @override
  void setFontSize(double size) => setState(() => _fontSize = size);

  @override
  void setTheme(ReaderTheme theme) => setState(() => _theme = theme);

  @override
  List<String> extractSentences() => _sentences;

  @override
  void highlightSentence(int index) {
    setState(() => _highlightedIndex = index);
  }

  @override
  void clearHighlight() => setState(() => _highlightedIndex = -1);

  // ── Widget build ──────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_controller == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_bionicEnabled) {
      return _buildBionicView();
    }

    return PdfViewPinch(
      controller: _controller!,
      onPageChanged: (page) => setState(() => _currentPage = page),
      builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
        options: const DefaultBuilderOptions(),
        documentLoaderBuilder: (_) =>
            const Center(child: CircularProgressIndicator()),
        pageLoaderBuilder: (_) =>
            const Center(child: CircularProgressIndicator()),
        errorBuilder: (_, error) => Center(child: Text('$error')),
      ),
    );
  }

  Widget _buildBionicView() {
    final text = _pageText[_currentPage] ?? '';
    final baseStyle = TextStyle(
      fontSize: _fontSize,
      color: _theme.foreground,
      height: 1.6,
    );

    return Container(
      color: _theme.background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: bionicParagraphs(text, baseStyle),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}
