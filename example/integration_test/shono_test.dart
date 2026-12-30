import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shono/shono.dart';

/// Runs the real engine on a device. Needs a connection for the models.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const speech = 'ask what you can do for your country';
  late String path;

  setUpAll(() async {
    final sample = await rootBundle.load('assets/jfk.m4a');
    path = '${(await getTemporaryDirectory()).path}/jfk.m4a';
    await File(path).writeAsBytes(Uint8List.sublistView(sample));
  });

  test('transcribes a file', () async {
    final shono = await Shono.load('en');
    addTearDown(shono.dispose);
    final transcript = await shono.transcribeFile(path).last;
    expect(transcript.text.toLowerCase(), contains(speech));
    expect(transcript.isFinal, isTrue);
    expect(transcript.progress, 1);
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('reports a file that cannot be read', () async {
    final shono = await Shono.load('en');
    addTearDown(shono.dispose);
    expect(shono.transcribeFile('/nope').last, throwsA(isA<ShonoException>()));
  });

  test('detects the language', () async {
    final detector = await LanguageDetector.load();
    addTearDown(detector.dispose);
    final detected = await detector.detectFile(path);
    expect(detected?.language.code, 'en');

    final silence = await detector.detect(Uint8List(32000));
    expect(silence, isNull);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
