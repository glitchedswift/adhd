import 'package:flutter/material.dart';
import '../models/reader_settings.dart';

/// Platform-agnostic renderer interface.
/// All TTS and bionic logic depends only on this abstract type.
abstract class ContentRenderer extends StatefulWidget {
  const ContentRenderer({super.key});

  @override
  ContentRendererState createState();
}

abstract class ContentRendererState<T extends ContentRenderer>
    extends State<T> {
  void applyBionic(bool enabled);
  void setFontSize(double size);
  void setTheme(ReaderTheme theme);

  /// Returns a flat ordered list of sentences suitable for TTS input.
  List<String> extractSentences();

  /// Scrolls to and visually highlights the sentence at [index].
  void highlightSentence(int index);

  void clearHighlight();
}
