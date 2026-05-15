import 'package:epub_view/epub_view.dart';
import 'package:flutter/material.dart';

import '../models/reader_settings.dart';
import 'bionic.dart';
import 'content_renderer.dart';
import 'sentence_splitter.dart';
import 'web_file_store.dart';

class EpubRenderer extends ContentRenderer {
  /// On web, [filePath] is the document ID used to look up bytes from
  /// [WebFileStore]; it is NOT an actual filesystem path.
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
  EpubController? _controller;
  bool _bionicEnabled = false;
  double _fontSize = 18.0;
  ReaderTheme _theme = ReaderTheme.light;
  String _fullText = '';
  List<String> _sentences = [];
  int _highlightedIndex = -1;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  Future<void> _initController() async {
    final bytes = getBytes(widget.filePath);
    if (bytes == null) {
      // Bytes not in store — document may have been lost on page reload.
      setState(() {});
      return;
    }
    final document = await EpubDocument.openData(bytes);
    if (!mounted) return;
    setState(() => _controller = EpubController(document: document));
  }

  // ── ContentRendererState ──────────────────────────────────────────────────

  @override
  void applyBionic(bool enabled) => setState(() => _bionicEnabled = enabled);

  @override
  void setFontSize(double size) => setState(() => _fontSize = size);

  @override
  void setTheme(ReaderTheme theme) => setState(() => _theme = theme);

  @override
  List<String> extractSentences() {
    if (_sentences.isEmpty && _fullText.isNotEmpty) {
      _sentences = splitSentences(_fullText);
    }
    return _sentences;
  }

  @override
  void highlightSentence(int index) =>
      setState(() => _highlightedIndex = index);

  @override
  void clearHighlight() => setState(() => _highlightedIndex = -1);

  // ── Widget build ──────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_controller == null) {
      return Center(
        child: getBytes(widget.filePath) == null
            ? const Text('File not available. Please re-open the document.')
            : const CircularProgressIndicator(),
      );
    }

    final baseStyle = TextStyle(
      fontSize: _fontSize,
      color: _theme.foreground,
      height: 1.6,
    );

    return Container(
      color: _theme.background,
      child: EpubView(
        controller: _controller!,
        builders: EpubViewBuilders<DefaultBuilderOptions>(
          options: const DefaultBuilderOptions(),
          chapterDividerBuilder: (_) => const Divider(height: 32),
          chapterBuilder: (context, chapter) {
            final paragraphs = chapter.paragraphs
                .map((p) => p.element.innerHtml)
                .join('\n\n');

            if (_fullText.isEmpty) {
              _fullText = chapter.paragraphs
                  .map((p) => p.element.text)
                  .join(' ');
            }

            if (_bionicEnabled) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: bionicParagraphs(paragraphs, baseStyle),
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text(paragraphs, style: baseStyle),
            );
          },
          loaderBuilder: (_, __) =>
              const Center(child: CircularProgressIndicator()),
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
