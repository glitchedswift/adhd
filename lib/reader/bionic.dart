import 'package:flutter/material.dart';

/// Pure-Dart bionic reading transform.
/// Bolts the first ~40 % of each word's characters.
InlineSpan bionicSpan(String text, TextStyle baseStyle) {
  final spans = <InlineSpan>[];
  final wordRegex = RegExp(r'(\S+)(\s*)');

  for (final match in wordRegex.allMatches(text)) {
    final word = match.group(1)!;
    final space = match.group(2)!;

    final boldLen = (word.length * 0.4).ceil().clamp(1, word.length);

    spans.add(TextSpan(
      text: word.substring(0, boldLen),
      style: baseStyle.copyWith(fontWeight: FontWeight.bold),
    ));

    if (boldLen < word.length) {
      spans.add(TextSpan(
        text: word.substring(boldLen),
        style: baseStyle,
      ));
    }

    if (space.isNotEmpty) {
      spans.add(TextSpan(text: space, style: baseStyle));
    }
  }

  return TextSpan(children: spans);
}

/// Splits [text] into paragraphs and returns a list of [RichText] widgets
/// with bionic styling applied.
List<Widget> bionicParagraphs(
  String text,
  TextStyle baseStyle, {
  EdgeInsetsGeometry padding = const EdgeInsets.only(bottom: 12),
}) {
  return text
      .split(RegExp(r'\n\n+'))
      .where((p) => p.trim().isNotEmpty)
      .map((p) => Padding(
            padding: padding,
            child: RichText(text: bionicSpan(p.trim(), baseStyle)),
          ))
      .toList();
}
