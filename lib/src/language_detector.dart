import 'dart:typed_data';

import 'engine.dart';
import 'languages.dart';
import 'model_store.dart';

typedef DetectedLanguage = ({Language language, double confidence});

/// Tells which language is spoken. A few seconds of speech are enough; only the
/// first 30 are used.
class LanguageDetector {
  LanguageDetector._(this._engine);

  final Engine _engine;

  /// Loads the detector, a one-time download of about 6 MB.
  static Future<LanguageDetector> load({ModelStore? store}) async {
    store ??= ModelStore();
    return LanguageDetector._(
      await Engine.open({
        'vad': await store.fetch('silero_vad.onnx'),
        'detector': await store.fetch('tinylid.bin'),
      }),
    );
  }

  /// The language of 16 kHz mono PCM16 audio, or null if there is no speech.
  ///
  /// Naming the languages you expect in [among] makes this far more reliable.
  Future<DetectedLanguage?> detect(
    Uint8List pcm, {
    Iterable<Language> among = languages,
  }) => _detect({}, among, audio: Stream.value(pcm));

  /// Like [detect], for an audio or video file.
  Future<DetectedLanguage?> detectFile(
    String path, {
    Iterable<Language> among = languages,
  }) => _detect({'path': path}, among);

  Future<DetectedLanguage?> _detect(
    Json input,
    Iterable<Language> among, {
    Stream<Uint8List>? audio,
  }) async {
    final codes = [for (final language in among) language.code];
    final answer = await _engine.run({
      'do': 'detect',
      'among': codes,
      ...input,
    }, audio: audio).single;
    final code = answer['language'] as String?;
    if (code == null) return null;
    final confidence = (answer['confidence'] as num).toDouble();
    return (language: languageOf(code), confidence: confidence);
  }

  void dispose() => _engine.close();
}
