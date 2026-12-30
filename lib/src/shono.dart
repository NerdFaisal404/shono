import 'dart:typed_data';

import 'package:record/record.dart';

import 'engine.dart';
import 'languages.dart';
import 'model_store.dart';
import 'transcript.dart';

/// The user did not allow the microphone.
class MicrophoneDenied extends ShonoException {
  const MicrophoneDenied() : super('Microphone permission denied');
}

/// Speech-to-text in one language, entirely on the device.
///
/// ```dart
/// final shono = await Shono.load('bn');
/// shono.listen().listen((transcript) => print(transcript.text));
/// await Future.delayed(const Duration(seconds: 10));
/// await shono.stop();
/// ```
///
/// Every method returns a stream of growing [Transcript]s. Cancel the
/// subscription to abandon the work, or use `.last` for just the result.
class Shono {
  Shono._(this.language, this._engine);

  /// Loads the model for a language such as `en`, `bn` or `ar-Gulf` (see
  /// [languages]), downloading about 35 MB the first time.
  static Future<Shono> load(
    String language, {
    void Function(double progress)? onProgress,
    ModelStore? store,
  }) async {
    final spoken = languageOf(language);
    store ??= ModelStore();
    return Shono._(
      spoken,
      await Engine.open({
        'vad': await store.fetch('silero_vad.onnx'),
        'recognizer': await store.fetch(
          '${spoken.model}.tzf',
          onProgress: onProgress,
        ),
      }),
    );
  }

  final Language language;
  final Engine _engine;
  AudioRecorder? _recorder;

  /// Transcribes the microphone until [stop].
  ///
  /// [hints] are names and terms to expect, such as a contact list. Throws
  /// [MicrophoneDenied] if the user refuses.
  Stream<Transcript> listen({List<String> hints = const []}) async* {
    final recorder = _recorder = AudioRecorder();
    try {
      if (!await recorder.hasPermission()) throw const MicrophoneDenied();
      final audio = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
          audioInterruption: AudioInterruptionMode.pauseResume,
          androidConfig: AndroidRecordConfig(
            audioSource: AndroidAudioSource.voiceRecognition,
          ),
        ),
      );
      yield* transcribe(audio, hints: hints);
    } finally {
      if (_recorder == recorder) _recorder = null;
      await recorder.dispose();
    }
  }

  /// Stops the microphone. The stream of [listen] then gives the final
  /// transcript and closes.
  Future<void> stop() async => _recorder?.stop();

  /// Transcribes live audio from elsewhere: 16 kHz mono PCM16, little-endian.
  Stream<Transcript> transcribe(
    Stream<Uint8List> audio, {
    List<String> hints = const [],
  }) => _run('listen', hints, audio: audio);

  /// Transcribes a file: WAV, MP3, M4A, FLAC or OGG Vorbis, or the AAC sound of
  /// an MP4 or MOV video.
  Stream<Transcript> transcribeFile(
    String path, {
    List<String> hints = const [],
  }) => _run('file', hints, path: path);

  Stream<Transcript> _run(
    String action,
    List<String> hints, {
    String? path,
    Stream<Uint8List>? audio,
  }) {
    var transcript = const Transcript();
    return _engine
        .run({
          'do': action,
          'language': language.code,
          'hints': hints,
          'path': ?path,
        }, audio: audio)
        .map((update) => transcript = transcript.next(update));
  }

  /// Frees the model, about 120 MB of memory.
  Future<void> dispose() async {
    await stop();
    _engine.close();
  }
}
