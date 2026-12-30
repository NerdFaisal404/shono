import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shono/shono.dart';

import 'speech_model.dart';
import 'transcript_view.dart';

/// Transcribes a recording or a video, and shows how fast it went.
class FilePage extends StatefulWidget {
  const FilePage(this.model, {super.key});

  final SpeechModel model;

  @override
  State<FilePage> createState() => _FilePageState();
}

class _FilePageState extends State<FilePage> {
  StreamSubscription<Transcript>? _work;
  var _transcript = const Transcript();
  String? _timing;

  Future<void> _sample() async {
    final sample = await rootBundle.load('assets/jfk.m4a');
    final file = File('${(await getTemporaryDirectory()).path}/jfk.m4a');
    await file.writeAsBytes(Uint8List.sublistView(sample));
    _transcribe(file.path);
  }

  Future<void> _pick() async {
    final path = (await FilePicker.pickFile())?.path;
    if (path != null) _transcribe(path);
  }

  void _transcribe(String path) {
    final shono = widget.model.shono;
    if (shono == null || !mounted) return;
    final watch = Stopwatch()..start();
    _work?.cancel();
    setState(() {
      _transcript = const Transcript();
      _timing = null;
      _work = shono
          .transcribeFile(path)
          .listen(
            (transcript) => setState(() {
              _transcript = transcript;
              if (transcript.isFinal && transcript.words.isNotEmpty) {
                final speech = _seconds(transcript.words.last.end);
                _timing = '$speech of speech in ${_seconds(watch.elapsed)}';
              }
            }),
            onError: (Object error) {
              if (mounted) showError(context, error);
            },
            onDone: () => setState(() => _work = null),
          );
    });
  }

  String _seconds(Duration time) =>
      '${(time.inMilliseconds / 1000).toStringAsFixed(1)} s';

  @override
  void dispose() {
    _work?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final ready = widget.model.shono != null && _work == null;
        return Column(
          children: [
            if (_work != null)
              LinearProgressIndicator(value: _transcript.progress),
            Expanded(
              child: TranscriptView(
                transcript: _transcript,
                language: widget.model.language,
                placeholder: 'Pick an audio or video file',
              ),
            ),
            if (_timing != null) Text(_timing!),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 12,
                children: [
                  OutlinedButton(
                    onPressed: ready ? _sample : null,
                    child: const Text('English sample'),
                  ),
                  FilledButton(
                    onPressed: ready ? _pick : null,
                    child: const Text('Pick a file'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
