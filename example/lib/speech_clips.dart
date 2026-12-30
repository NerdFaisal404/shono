import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shono/shono.dart';

/// A recording of a person reading [text], from `assets/speech/`.
class SpeechClip {
  const SpeechClip(this.file, this.language, this.text);

  static Future<List<SpeechClip>> all() async {
    final json = await rootBundle.loadString('assets/speech/clips.json');
    return [
      for (final clip in jsonDecode(json) as List<dynamic>)
        SpeechClip(
          clip['file'] as String,
          languageOf(clip['language'] as String),
          clip['text'] as String,
        ),
    ];
  }

  final String file;
  final Language language;

  /// What was read out, written by people.
  final String text;

  bool get isWav => file.endsWith('.wav');

  Future<Uint8List> _bytes() async =>
      Uint8List.sublistView(await rootBundle.load('assets/speech/$file'));

  /// Copies the clip out of the app bundle, for `Shono.transcribeFile`.
  Future<String> save() async {
    final path = '${(await getTemporaryDirectory()).path}/$file';
    await File(path).writeAsBytes(await _bytes());
    return path;
  }

  /// The audio of a WAV clip in pieces of 100 ms, for `Shono.transcribe`. With
  /// [live] they come at the pace of a microphone.
  Stream<Uint8List> speak({bool live = false}) async* {
    const piece = Duration(milliseconds: 100);
    final pcm = Uint8List.sublistView(await _bytes(), 44); // after the header
    final watch = Stopwatch()..start();
    for (var start = 0; start < pcm.length; start += 3200) {
      final wait = piece * (start ~/ 3200 + 1) - watch.elapsed;
      if (live && wait > Duration.zero) await Future<void>.delayed(wait);
      final end = (start + 3200).clamp(0, pcm.length);
      yield Uint8List.sublistView(pcm, start, end);
    }
  }
}
