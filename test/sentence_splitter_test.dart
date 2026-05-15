import 'package:flutter_test/flutter_test.dart';
import 'package:focus/reader/sentence_splitter.dart';

void main() {
  group('splitSentences', () {
    test('splits basic sentences', () {
      final result = splitSentences('Hello world. How are you? I am fine!');
      expect(result, ['Hello world.', 'How are you?', 'I am fine!']);
    });

    test('does not split on Mr. abbreviation', () {
      final result = splitSentences('Mr. Smith went to the store. He bought milk.');
      expect(result.length, 2);
      expect(result[0], contains('Mr.'));
    });

    test('returns empty list for empty string', () {
      expect(splitSentences(''), isEmpty);
    });

    test('handles single sentence without terminal', () {
      final result = splitSentences('No punctuation here');
      expect(result, ['No punctuation here']);
    });

    test('collapses excess whitespace', () {
      final result = splitSentences('  First.   Second.  ');
      expect(result.length, 2);
    });

    test('Dr. abbreviation is preserved', () {
      final result = splitSentences('Dr. Jones said hello. She smiled.');
      expect(result.length, 2);
    });
  });
}
