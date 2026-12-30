import 'package:meta/meta.dart';

/// A recognized word, with its punctuation and its place in the audio.
class Word {
  const Word(this.text, this.start, this.end, {this.joined = false});

  /// From the engine's `[text, start, end, joined]`.
  @internal
  factory Word.fromJson(List<dynamic> json) {
    Duration time(dynamic seconds) =>
        Duration(milliseconds: ((seconds as num) * 1000).round());
    return Word(
      json[0] as String,
      time(json[1]),
      time(json[2]),
      joined: json[3] as bool,
    );
  }

  final String text;
  final Duration start;
  final Duration end;

  /// Written without a space before it, as in Chinese or Khmer.
  final bool joined;

  @override
  String toString() => text;
}

/// Everything heard so far.
class Transcript {
  const Transcript({
    this.words = const [],
    this.guess = const [],
    this.progress,
    this.isFinal = false,
  });

  /// Words that will not change any more.
  final List<Word> words;

  /// The sentence being spoken. It is revised as more of it is heard.
  final List<Word> guess;

  /// How much of a file is done, from 0 to 1. Null for live audio.
  final double? progress;

  /// Whether this is the last update.
  final bool isFinal;

  /// All of it, ready to show.
  String get text => join([...words, ...guess]);

  /// This transcript followed by an engine update.
  @internal
  Transcript next(Map<String, dynamic> update) {
    List<Word>? parse(String key) => (update[key] as List<dynamic>?)
        ?.map((word) => Word.fromJson(word as List<dynamic>))
        .toList();

    final added = parse('words') ?? const [];
    final isFinal = update['done'] == true;
    return Transcript(
      words: added.isEmpty ? words : List.unmodifiable([...words, ...added]),
      // Newly settled words used to be part of the guess.
      guess: isFinal
          ? const []
          : parse('guess') ?? (added.isEmpty ? guess : const []),
      progress: (update['progress'] as num?)?.toDouble() ?? progress,
      isFinal: isFinal,
    );
  }

  /// Writes [words] as text, with spaces where the language has them.
  static String join(Iterable<Word> words) {
    final text = StringBuffer();
    for (final word in words) {
      if (text.isNotEmpty && !word.joined) text.write(' ');
      text.write(word.text);
    }
    return text.toString();
  }

  @override
  String toString() => text;
}
