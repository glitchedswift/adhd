import 'package:flutter/material.dart';

import '../models/document.dart';
import 'content_renderer.dart';
import 'epub_renderer_mobile.dart';
import 'pdf_renderer.dart';
import 'web_renderer_mobile.dart';

ContentRenderer buildRenderer({
  required Document doc,
  required GlobalKey<ContentRendererState> key,
  String? savedPosition,
}) {
  return switch (doc.type) {
    DocumentType.epub => EpubRenderer(
        key: key,
        filePath: doc.source,
        initialCfi: savedPosition,
      ),
    DocumentType.pdf => PdfRenderer(
        key: key,
        filePath: doc.source,
        initialPage: int.tryParse(savedPosition ?? '') ?? 1,
      ),
    DocumentType.webpage => WebPageRenderer(
        key: key,
        url: doc.source,
      ),
  };
}
