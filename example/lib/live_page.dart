import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shono/shono.dart';

import 'speech_model.dart';
import 'transcript_view.dart';

/// Live captions from the microphone.
class LivePage extends StatefulWidget {
  const LivePage(this.model, {super.key});

  final SpeechModel model;

  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage> {
  StreamSubscription<Transcript>? _listening;
  var _transcript = const Transcript();

  void _start(Shono shono) {
    setState(() {
      _transcript = const Transcript();
      _listening = shono.listen().listen(
        (transcript) => setState(() => _transcript = transcript),
        onError: (Object error) {
          if (mounted) showError(context, error);
        },
        onDone: () => setState(() => _listening = null),
      );
    });
  }

  @override
  void dispose() {
    _listening?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final shono = widget.model.shono;
        final listening = _listening != null;
        return Column(
          children: [
            Expanded(
              child: TranscriptView(
                transcript: _transcript,
                language: widget.model.language,
                placeholder: switch (widget.model) {
                  SpeechModel(:final error?) => '$error',
                  SpeechModel(shono: null) => 'Getting the model ready',
                  _ when listening => 'Listening',
                  _ => 'Tap the microphone and speak',
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: FloatingActionButton.large(
                tooltip: listening ? 'Stop' : 'Start',
                onPressed: shono == null
                    ? null
                    : listening
                    ? shono.stop
                    : () => _start(shono),
                child: Icon(listening ? Icons.stop : Icons.mic),
              ),
            ),
          ],
        );
      },
    );
  }
}
