import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus/reader/bionic.dart';

void main() {
  const baseStyle = TextStyle(fontSize: 18);

  group('bionicSpan', () {
    test('produces a TextSpan with children', () {
      final span = bionicSpan('Hello World', baseStyle);
      expect(span, isA<TextSpan>());
      final ts = span as TextSpan;
      expect(ts.children, isNotNull);
      expect(ts.children!.isNotEmpty, true);
    });

    test('first word chunk is bold', () {
      final span = bionicSpan('Hello', baseStyle) as TextSpan;
      final first = span.children!.first as TextSpan;
      expect(first.style?.fontWeight, FontWeight.bold);
    });

    test('single-char word gets bold', () {
      final span = bionicSpan('I am', baseStyle) as TextSpan;
      final first = span.children!.first as TextSpan;
      expect(first.style?.fontWeight, FontWeight.bold);
    });

    test('empty string returns empty span', () {
      final span = bionicSpan('', baseStyle) as TextSpan;
      expect(span.children ?? [], isEmpty);
    });
  });
}
