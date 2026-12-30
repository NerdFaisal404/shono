import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shono/shono.dart';
import 'package:shono_example/speech_clips.dart';
import 'package:shono_example/word_errors.dart';

/// Transcribes people speaking six languages, and prints rows for
/// `doc/test-cases.md`: `flutter test integration_test/languages_test.dart`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const codes = ['en', 'bn', 'ar', 'hi', 'ur', 'es'];
  final among = codes.map(languageOf).toList();
  late List<SpeechClip> clips;

  setUpAll(() async => clips = await SpeechClip.all());

  void row(List<Object?> cells) {
    // ignore: avoid_print
    print('CASE | ${Platform.operatingSystem} | ${cells.join(' | ')} |');
  }

  for (final code in codes) {
    final name = languageOf(code).name;

    test('$name: files and live audio', () async {
      final shono = await Shono.load(code);
      addTearDown(shono.dispose);

      var errors = 0;
      var words = 0;
      for (final clip in clips.where((clip) => clip.language.code == code)) {
        final path = await clip.save();
        final watch = Stopwatch()..start();
        final heard = await shono.transcribeFile(path).last;
        final time = watch.elapsedMilliseconds;
        final score = wordErrors(clip.text, heard.text);
        errors += score.errors;
        words += score.words;
        row(['file', clip.file, score.errors, score.words, time, heard.text]);
        expect(heard.isFinal, isTrue);

        if (clip.isWav) {
          final live = await shono.transcribe(clip.speak()).last;
          final score = wordErrors(clip.text, live.text);
          row(['live', clip.file, score.errors, score.words, '', live.text]);
          expect(live.isFinal, isTrue);
          expect(score.errors / score.words, lessThan(0.5));
        }
      }
      // Three clips are too few to measure accuracy. This catches a language
      // that stopped working.
      expect(errors / words, lessThan(0.4));
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  test('detects each language', () async {
    final detector = await LanguageDetector.load();
    addTearDown(detector.dispose);
    for (final clip in clips.where((clip) => clip.isWav)) {
      final path = await clip.save();
      final detected = await detector.detectFile(path, among: among);
      final percent = ((detected?.confidence ?? 0) * 100).round();
      row(['detect', clip.file, detected?.language, '$percent%']);
      expect(detected?.language.code, clip.language.code);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
