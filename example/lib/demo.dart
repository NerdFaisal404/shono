import 'package:material_ui/material_ui.dart';
import 'package:shono/shono.dart';

import 'speech_clips.dart';
import 'transcript_view.dart';

/// Captions people speaking six languages, one after the other. The videos in
/// the README are recordings of this:
/// `flutter run -t lib/demo.dart`, or with `--dart-define=LANGUAGE=bn` for one.
///
/// Recordings stand in for the microphone, so every run hears the same. They
/// reach Shono at the pace of speech, as its live audio.
void main() => runApp(
  MaterialApp(
    title: 'Shono',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B6E5F)),
    ),
    home: const DemoPage(),
  ),
);

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  static const _only = String.fromEnvironment('LANGUAGE');

  SpeechClip? _clip;
  var _speaking = false;
  var _transcript = const Transcript();

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final clips = [
      for (final clip in await SpeechClip.all())
        if (clip.isWav && (_only.isEmpty || clip.language.code == _only)) clip,
    ];
    for (final clip in clips) {
      if (!mounted) return;
      setState(() {
        _clip = clip;
        _transcript = const Transcript();
      });
      final shono = await Shono.load(clip.language.code);
      await _pause(2);
      if (mounted) setState(() => _speaking = true);
      await for (final transcript in shono.transcribe(clip.speak(live: true))) {
        if (mounted) setState(() => _transcript = transcript);
      }
      if (mounted) setState(() => _speaking = false);
      await _pause(3);
      await shono.dispose();
    }
  }

  Future<void> _pause(int seconds) =>
      Future<void>.delayed(Duration(seconds: seconds));

  @override
  Widget build(BuildContext context) {
    final clip = _clip;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shono'),
        actions: [
          Text(clip?.language.name ?? '', style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 24),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: clip == null
                  ? const SizedBox()
                  : TranscriptView(
                      transcript: _transcript,
                      language: clip.language,
                      placeholder: _speaking ? 'Listening' : 'Ready',
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: CircleAvatar(
                radius: 48,
                backgroundColor: _speaking
                    ? colors.primary
                    : colors.primaryContainer,
                foregroundColor: _speaking
                    ? colors.onPrimary
                    : colors.onPrimaryContainer,
                child: Icon(_speaking ? Icons.graphic_eq : Icons.mic, size: 40),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
