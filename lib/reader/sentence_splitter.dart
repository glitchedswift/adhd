/// Simple sentence splitter that handles common abbreviations.
library;

const _abbreviations = {
  'mr', 'mrs', 'ms', 'dr', 'prof', 'sr', 'jr',
  'vs', 'etc', 'fig', 'no', 'pp', 'vol', 'rev',
  'approx', 'dept', 'est', 'inc', 'ltd',
};

final _terminator = RegExp(r'([.!?]+)\s+');

List<String> splitSentences(String text) {
  final cleaned = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (cleaned.isEmpty) return [];

  final sentences = <String>[];
  var start = 0;

  for (final match in _terminator.allMatches(cleaned)) {
    final before = cleaned.substring(start, match.start).trim();
    if (before.isEmpty) {
      start = match.end;
      continue;
    }

    // Skip if preceding token is a known abbreviation
    final words = before.split(' ');
    final lastWord = words.last.toLowerCase().replaceAll('.', '');
    if (_abbreviations.contains(lastWord)) {
      continue;
    }

    sentences.add(before + match.group(1)!);
    start = match.end;
  }

  final tail = cleaned.substring(start).trim();
  if (tail.isNotEmpty) sentences.add(tail);

  return sentences.where((s) => s.trim().isNotEmpty).toList();
}
