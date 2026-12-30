import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';
import 'package:shono/shono.dart';

import 'speech_model.dart';
import 'transcript_view.dart';

/// Records a few seconds, finds the language, then transcribes in it.
class DetectPage extends StatefulWidget {
  const DetectPage(this.model, {super.key});

  final SpeechModel model;

  @override
  State<DetectPage> createState() => _DetectPageState();
}

class _DetectPageState extends State<DetectPage> {
  static const _duration = Duration(seconds: 5);

  final _recorder = AudioRecorder();
  var _status = 'Speak for five seconds in any language';
  var _busy = false;
  DetectedLanguage? _detected;
  var _transcript = const Transcript();

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _detected = null;
      _transcript = const Transcript();
    });
    try {
      if (!await _recorder.hasPermission()) throw const MicrophoneDenied();
      _show('Say something in any language');
      final audio = await _record();

      _show('Finding the language');
      final detector = await LanguageDetector.load();
      final detected = await detector.detect(audio);
      detector.dispose();
      if (!mounted) return;
      if (detected == null) return _show('No speech heard');
      setState(() => _detected = detected);

      _show('Getting the ${detected.language} model');
      await widget.model.load(detected.language.code);
      final shono = widget.model.shono;
      if (shono == null) return;
      final transcript = await shono.transcribe(Stream.value(audio)).last;
      if (mounted) setState(() => _transcript = transcript);
    } catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Uint8List> _record() async {
    final audio = BytesBuilder(copy: false);
    final stream = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
      ),
    );
    final done = stream.forEach(audio.add);
    await Future<void>.delayed(_duration);
    await _recorder.stop();
    await done;
    return audio.takeBytes();
  }

  void _show(String status) {
    if (mounted) setState(() => _status = status);
  }

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detected = _detected;
    return Column(
      children: [
        if (detected != null)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Chip(
              label: Text(
                '${detected.language}, '
                '${(detected.confidence * 100).round()}% sure',
              ),
            ),
          ),
        Expanded(
          child: TranscriptView(
            transcript: _transcript,
            language: detected?.language ?? widget.model.language,
            placeholder: _status,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: FilledButton.icon(
            onPressed: _busy ? null : _run,
            icon: const Icon(Icons.graphic_eq),
            label: Text(_busy ? 'Working' : 'Detect my language'),
          ),
        ),
      ],
    );
  }
}
