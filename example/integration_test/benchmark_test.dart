import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shono/shono.dart';

/// Measures this device and prints a row for the README's table:
/// `flutter test integration_test/benchmark_test.dart`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('benchmark', () async {
    final sample = await rootBundle.load('assets/jfk.wav');
    final path = '${(await getTemporaryDirectory()).path}/jfk.wav';
    await File(path).writeAsBytes(Uint8List.sublistView(sample));

    final english = languageOf('en');
    await ModelStore().fetch('silero_vad.onnx');
    await ModelStore().fetch('${english.model}.tzf');

    final memory = ProcessInfo.currentRss;
    final watch = Stopwatch()..start();
    final shono = await Shono.load('en');
    addTearDown(shono.dispose);
    final loading = watch.elapsedMilliseconds;

    // A file: seconds of speech per second of work, the median of five runs.
    final pcm = Uint8List.sublistView(sample, 44); // after the WAV header
    final runs = <int>[];
    for (var run = 0; run < 5; run++) {
      watch.reset();
      final transcript = await shono.transcribeFile(path).last;
      runs.add(watch.elapsedMicroseconds);
      expect(transcript.text, contains('your country'));
    }
    runs.sort();
    final speed = pcm.length / 32000 / (runs[2] / 1e6);

    // Live: audio at the pace of a microphone.
    Stream<Uint8List> speak() async* {
      const piece = Duration(milliseconds: 100);
      watch.reset();
      for (var i = 0; (i + 1) * 3200 <= pcm.length; i++) {
        final wait = piece * (i + 1) - watch.elapsed;
        if (wait > Duration.zero) await Future<void>.delayed(wait);
        yield Uint8List.sublistView(pcm, i * 3200, (i + 1) * 3200);
      }
      watch.reset(); // from here on it times the final transcript
    }

    // How long after a word is spoken is it first on screen?
    final delays = <int>[];
    var shown = 0;
    await for (final transcript in shono.transcribe(speak())) {
      final words = [...transcript.words, ...transcript.guess];
      if (transcript.isFinal) {
        expect(transcript.text, contains('your country'));
      } else if (words.length > shown) {
        delays.add((watch.elapsed - words.last.end).inMilliseconds);
        shown = words.length;
      }
    }
    final finishing = watch.elapsedMilliseconds;
    delays.sort();
    final used = (ProcessInfo.currentRss - memory) >> 20;

    // ignore: avoid_print
    print(
      'BENCHMARK | ${Platform.operatingSystem} '
      '${Platform.operatingSystemVersion} | $loading ms '
      '| ${speed.toStringAsFixed(1)}x | ${delays[delays.length ~/ 2]} ms '
      '| $finishing ms | $used MB |',
    );
  }, timeout: const Timeout(Duration(minutes: 10)));
}
