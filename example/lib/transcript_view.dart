import 'package:flutter/material.dart';
import 'package:shono/shono.dart';

const _rightToLeft = {'ar', 'fa', 'he', 'ur', 'ku-Sorani'};

/// The transcript, following the speaker. The sentence still being worked out
/// is dimmed.
class TranscriptView extends StatelessWidget {
  const TranscriptView({
    super.key,
    required this.transcript,
    required this.language,
    required this.placeholder,
  });

  final Transcript transcript;
  final Language language;
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.headlineSmall!.copyWith(height: 1.45);
    if (transcript.text.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            placeholder,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium!.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ),
      );
    }
    final isRightToLeft = _rightToLeft.any(language.code.startsWith);
    final settled = Transcript.join(transcript.words);
    return SingleChildScrollView(
      reverse: true,
      padding: const EdgeInsets.all(24),
      child: SizedBox(
        width: double.infinity,
        child: SelectableText.rich(
          textDirection: isRightToLeft ? TextDirection.rtl : TextDirection.ltr,
          TextSpan(
            style: style,
            children: [
              TextSpan(text: settled),
              TextSpan(
                text: transcript.text.substring(settled.length),
                style: TextStyle(color: theme.colorScheme.outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void showError(BuildContext context, Object error) {
  if (!context.mounted) return;
  final message = error is ShonoException ? error.message : '$error';
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));
}
