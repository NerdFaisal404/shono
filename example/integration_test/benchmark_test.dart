import 'dart:io';
import 'dart:typed_data';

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
    final pcm = Uint8List.sublistView(sample, 44); // after the WAV header
    final seconds = pcm.length / 2 / 16000;

    await (await Shono.load('en')).dispose(); // downloads the model

    final memory = ProcessInfo.currentRss;
    final loading = Stopwatch()..start();
    final shono = await Shono.load('en');
    loading.stop();
    addTearDown(shono.dispose);

    /// Seconds of speech per second of work, the median of five runs.
    Future<double> speed(Stream<Transcript> Function() transcribe) async {
      final times = <int>[];
      for (var run = 0; run < 5; run++) {
        final watch = Stopwatch()..start();
        final transcript = await transcribe().last;
        times.add(watch.elapsedMicroseconds);
        expect(transcript.text, contains('your country'));
      }
      times.sort();
      return seconds / (times[2] / 1e6);
    }

    // The microphone gives audio in small pieces, and so does this.
    Stream<Uint8List> pieces() async* {
      for (var at = 0; at < pcm.length; at += 3200) {
        yield Uint8List.sublistView(
          pcm,
          at,
          (at + 3200).clamp(0, pcm.length),
        );
      }
    }

    final file = await speed(() => shono.transcribeFile(path));
    final live = await speed(() => shono.transcribe(pieces()));
    final used = (ProcessInfo.currentRss - memory) / (1 << 20);

    // ignore: avoid_print
    print(
      'BENCHMARK | ${Platform.operatingSystem} '
      '${Platform.operatingSystemVersion} | ${loading.elapsedMilliseconds} ms '
      '| ${file.toStringAsFixed(1)}x | ${live.toStringAsFixed(1)}x '
      '| ${used.round()} MB |',
    );
  }, timeout: const Timeout(Duration(minutes: 10)));
}
