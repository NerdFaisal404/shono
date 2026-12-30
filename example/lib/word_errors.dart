import 'dart:math';

/// How many words of [expected] were missed, added or changed in [actual], and
/// how many there are. Capitals, punctuation and optional vowel marks do not
/// count.
({int errors, int words}) wordErrors(String expected, String actual) {
  final a = _words(expected);
  final b = _words(actual);
  var row = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final next = [i];
    for (var j = 1; j <= b.length; j++) {
      final change = row[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      next.add([change, row[j] + 1, next[j - 1] + 1].reduce(min));
    }
    row = next;
  }
  return (errors: row.last, words: a.length);
}

/// Letters that Unicode can write in one piece or in two.
const _composed = {
  '\u09AF\u09BC': '\u09DF', // Bengali yya
  '\u09A1\u09BC': '\u09DC', // Bengali rra
  '\u09A2\u09BC': '\u09DD', // Bengali rha
  '\u0915\u093C': '\u0958', // Hindi qa
  '\u0916\u093C': '\u0959', // Hindi khha
  '\u0917\u093C': '\u095A', // Hindi ghha
  '\u091C\u093C': '\u095B', // Hindi za
  '\u0921\u093C': '\u095C', // Hindi dddha
  '\u0922\u093C': '\u095D', // Hindi rha
  '\u092B\u093C': '\u095E', // Hindi fa
};

List<String> _words(String text) {
  text = text.toLowerCase();
  _composed.forEach((two, one) => text = text.replaceAll(two, one));
  return text
      // Arabic and Urdu vowel marks, and zero-width joiners.
      .replaceAll(RegExp('[\u064B-\u0652\u0640\u200C\u200D]'), '')
      .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}\s]', unicode: true), ' ')
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
}
