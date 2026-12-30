import 'package:flutter_test/flutter_test.dart';
import 'package:shono/shono.dart';
import 'package:shono/src/checksums.dart';

void main() {
  List<dynamic> word(String text, {bool joined = false}) => [
    text,
    0,
    1,
    joined,
  ];

  test('settled words replace the guess they came from', () {
    var transcript = const Transcript().next({
      'words': <dynamic>[],
      'guess': [word('Hello'), word('word')],
      'done': false,
    });
    expect(transcript.text, 'Hello word');
    expect(transcript.words, isEmpty);

    transcript = transcript.next({
      'words': [word('Hello'), word('world.')],
      'guess': null,
      'done': false,
    });
    expect(transcript.text, 'Hello world.');
    expect(transcript.guess, isEmpty);

    transcript = transcript.next({'words': <dynamic>[], 'done': true});
    expect(transcript.text, 'Hello world.');
    expect(transcript.isFinal, isTrue);
  });

  test('joined words are written without spaces', () {
    final transcript = const Transcript().next({
      'words': [word('你', joined: true), word('好', joined: true), word('OK')],
    });
    expect(transcript.text, '你好 OK');
  });

  test('file progress carries over', () {
    final half = const Transcript().next({
      'words': <dynamic>[],
      'progress': 0.5,
    });
    expect(half.next({'words': <dynamic>[]}).progress, 0.5);
  });

  test('languages are found by code, or by the code of their variants', () {
    expect(languageOf('ar-Gulf').name, 'Arabic (Gulf)');
    expect(languageOf('zh').code, 'zh-Hans');
    expect(() => languageOf('xx'), throwsArgumentError);
  });

  test('every language is listed once and has a checksum', () {
    final codes = {for (final language in languages) language.code};
    expect(codes, hasLength(languages.length));
    for (final language in languages) {
      expect(checksums, contains('${language.model}.tzf'));
    }
  });
}
