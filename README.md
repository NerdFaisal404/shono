# Shono

**Offline speech-to-text for Flutter.** Live captions and file transcription in 75 languages, with models of about
35 MB. No cloud, no API keys, no per-minute bill, and the audio never leaves the phone.

*Shono* (শোনো) is Bangla for "listen".

```dart
final shono = await Shono.load('en');

shono.listen().listen((transcript) {
  setState(() => caption = transcript.text);
});
```

- **Live.** Words appear as they are spoken, then settle once the sentence is complete.
- **Files.** WAV, MP3, M4A, FLAC, OGG Vorbis, and the AAC sound of MP4 and MOV videos.
- **Ready to read.** Punctuation, capital letters, and the time of every word.
- **Language detection.** Find out what is being spoken before you transcribe it.
- **Stays smooth.** Recognition has its own native thread on the fast cores, so the UI isolate only gets results.

## Install

```sh
flutter pub add shono
```

Needs Flutter 3.44, Android 6 (API 23) or iOS 13.

**iOS**: add to `ios/Runner/Info.plist`

```xml
<key>NSMicrophoneUsageDescription</key>
<string>To write down what you say.</string>
```

**Android**: the microphone permission is included. Downloading models in release builds needs this in
`android/app/src/main/AndroidManifest.xml`

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

## Use

### Live captions

```dart
final shono = await Shono.load(
  'bn',
  onProgress: (progress) => print('Downloading ${(progress * 100).round()}%'),
);

shono.listen().listen(
  (transcript) => print(transcript.text),
  onError: (error) => print(error), // MicrophoneDenied, for one
  onDone: () => print('Stopped'),
);

// Later. The stream gives the final transcript, then closes.
await shono.stop();
```

The model is downloaded the first time and kept. After that everything works in airplane mode.

To style the unfinished sentence differently, use the two parts of a transcript:

```dart
Text.rich(TextSpan(children: [
  TextSpan(text: Transcript.join(transcript.words)),  // settled
  TextSpan(text: ' ${Transcript.join(transcript.guess)}', style: dimmed),  // may change
]));
```

### Files

```dart
final transcript = await shono.transcribeFile('/path/to/interview.m4a').last;

for (final word in transcript.words) {
  print('${word.start}  $word');
}
```

Listen to the stream instead of using `.last` to show text as it comes, with `transcript.progress` from 0 to 1. Cancel
the subscription to stop.

### Which language is it?

```dart
final detector = await LanguageDetector.load();
final detected = await detector.detectFile(
  path,
  among: [languageOf('en'), languageOf('bn'), languageOf('ar')],
);
print(detected); // (confidence: 0.98, language: Bengali), or null without speech
```

Leave out `among` to consider every language. Naming the ones you expect is much more reliable. For audio in memory,
use `detector.detect(pcm)`.

### Names and jargon

```dart
shono.listen(hints: ['RevenueCat', 'Cumilla', 'Dr. Rahman']);
```

### Your own audio

`shono.transcribe(stream)` takes any stream of 16 kHz mono PCM16, from a call or a Bluetooth device for example.

### Clean up

A loaded model takes about 120 MB of memory. Call `shono.dispose()` when you are done with it.

## Hosting the models

By default models come from [tinyasr's GitHub repository](https://github.com/dkaraush/tinyasr/tree/main/models), which is
fine for trying things out. For an app with many users, copy the `.gz` files you need, always including
`silero_vad.onnx.gz`, to your own storage:

```dart
final store = ModelStore(source: Uri.parse('https://cdn.example.com/models/'));
final shono = await Shono.load('en', store: store);
```

Every download is checked against a SHA-256 in this package. `store.has(language)` tells whether a model is on the
device, and `store.delete(language)` removes it.

## Languages

Pass the code to `Shono.load`. Languages in the same row share one download.

| Languages | Download |
|---|---|
| English `en`, Russian `ru`, Ukrainian `uk` | 33 MB |
| Spanish `es`, Italian `it`, Portuguese `pt` | 32 MB |
| French `fr`, German `de` | 32 MB |
| Arabic `ar`, Arabic (Egypt) `ar-EG`, Arabic (Levant) `ar-Levantine`, Arabic (Gulf) `ar-Gulf`, Arabic (Iraq) `ar-IQ`, Arabic (Morocco) `ar-MA`, Arabic (Algeria) `ar-DZ`, Arabic (Tunisia) `ar-TN`, Arabic (Libya) `ar-LY`, Arabic (Sudan) `ar-SD`, Arabic (Yemen) `ar-YE`, Arabic (Mauritania) `ar-MR` | 31 MB |
| Bengali `bn` | 36 MB |
| Hindi `hi`, Marathi `mr`, Urdu `ur` | 32 MB |
| Indonesian `id`, Malay `ms` | 31 MB |
| Turkish `tr`, Azerbaijani `az` | 31 MB |
| Chinese (Simplified) `zh-Hans`, Chinese (Traditional) `zh-Hant` | 37 MB |
| Cantonese `yue` | 40 MB |
| Japanese `ja`, Japanese (Hiragana) `ja-Hira`, Japanese (Katakana) `ja-Kana` | 39 MB |
| Korean `ko` | 38 MB |
| Vietnamese `vi` | 37 MB |
| Thai `th`, Lao `lo` | 37 MB |
| Burmese `my` | 36 MB |
| Khmer `km` | 30 MB |
| Persian `fa` | 36 MB |
| Gujarati `gu`, Punjabi `pa`, Sinhala `si`, Odia `or`, Assamese `as` | 38 MB |
| Tamil `ta`, Telugu `te`, Kannada `kn`, Malayalam `ml` | 39 MB |
| Polish `pl`, Czech `cs`, Slovak `sk` | 32 MB |
| Bulgarian `bg`, Serbian (Cyrillic) `sr`, Serbian (Latin) `sr_latn`, Croatian `hr`, Bosnian `bs`, Slovenian `sl`, Macedonian `mk` | 37 MB |
| Romanian `ro`, Albanian `sq` | 37 MB |
| Hungarian `hu`, Finnish `fi`, Estonian `et` | 38 MB |
| Dutch `nl`, Swedish `sv`, Norwegian (Bokmål) `no-Bokmål`, Norwegian (Nynorsk) `no-Nynorsk`, Danish `da`, Icelandic `is`, Afrikaans `af` | 38 MB |
| Greek `el` | 36 MB |
| Hebrew `he` | 38 MB |
| Georgian `ka`, Armenian `hy` | 37 MB |
| Kazakh `kk`, Kyrgyz `ky` | 38 MB |
| Lithuanian `lt`, Latvian `lv` | 37 MB |
| Kurdish (Kurmanji) `ku-Kurmanji`, Kurdish (Sorani) `ku-Sorani` | 37 MB |
| Tatar `tt`, Bashkir `ba` | 38 MB |
| Uzbek (Latin) `uz-Latn`, Uzbek (mixed) `uz-Latin-Russian`, Uzbek (Cyrillic) `uz-Cyrl` | 34 MB |
| Mongolian `mn` | 37 MB |
| Tajik `tg` | 37 MB |
| Turkmen `tk` | 37 MB |
| Amharic `am` | 37 MB |
| Belarusian `be` | 37 MB |

Accuracy differs a lot between languages. See [tinyasr's benchmark](https://dkaraush.github.io/tinyasr/benchmark.html)
for word error rates next to Apple's and Google's on-device recognizers, and try yours in the
[web demo](https://dkaraush.github.io/tinyasr/web/).

## Example

[`example/`](example) is an app with live captions, file transcription and language detection.

```sh
cd example && flutter run --release
```

Use `--release` to judge speed on your own phone.

## Good to know

- One language per `Shono`. The Bengali model also handles English words mixed into Bangla.
- Synthetic voices are sometimes not recognized at all. Test with people.
- The native library adds about 3 MB per CPU architecture.
- Phones that are too slow for live captions fall behind rather than drop audio.
- No Rust needed: apps get a prebuilt library, checked against a SHA-256. To build it yourself, add this to your app's
  `pubspec.yaml`:

  ```yaml
  hooks:
    user_defines:
      shono:
        build_from_source: true
  ```

## Credits

The recognition is [tinyasr](https://github.com/dkaraush/tinyasr) and its models (Apache 2.0), with
[Silero VAD](https://github.com/snakers4/silero-vad) (MIT). The models were trained mainly on
[YODAS v3](https://huggingface.co/datasets/espnet/yodas3) (CC BY 3.0). Files are decoded by
[Symphonia](https://github.com/pdeljanov/Symphonia) (MPL 2.0), and the microphone comes from
[record](https://pub.dev/packages/record).

Shono is an independent project, not affiliated with tinyasr's authors. [Apache 2.0](LICENSE).
