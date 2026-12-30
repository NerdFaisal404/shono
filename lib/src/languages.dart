/// A language Shono can transcribe.
class Language {
  const Language(this.code, this.name, this.model);

  /// What to pass to `Shono.load`, such as `bn` or `ar-Gulf`.
  final String code;

  /// English name.
  final String name;

  /// The model file behind it. Languages that share a model share the download.
  final String model;

  @override
  String toString() => name;
}

/// Every supported language and variant, most widely used models first.
const languages = [
  Language('en', 'English', 'en-ru-uk'),
  Language('ru', 'Russian', 'en-ru-uk'),
  Language('uk', 'Ukrainian', 'en-ru-uk'),
  Language('es', 'Spanish', 'en-es-it-pt'),
  Language('it', 'Italian', 'en-es-it-pt'),
  Language('pt', 'Portuguese', 'en-es-it-pt'),
  Language('fr', 'French', 'fr-de'),
  Language('de', 'German', 'fr-de'),
  Language('ar', 'Arabic', 'ar'),
  Language('ar-EG', 'Arabic (Egypt)', 'ar'),
  Language('ar-Levantine', 'Arabic (Levant)', 'ar'),
  Language('ar-Gulf', 'Arabic (Gulf)', 'ar'),
  Language('ar-IQ', 'Arabic (Iraq)', 'ar'),
  Language('ar-MA', 'Arabic (Morocco)', 'ar'),
  Language('ar-DZ', 'Arabic (Algeria)', 'ar'),
  Language('ar-TN', 'Arabic (Tunisia)', 'ar'),
  Language('ar-LY', 'Arabic (Libya)', 'ar'),
  Language('ar-SD', 'Arabic (Sudan)', 'ar'),
  Language('ar-YE', 'Arabic (Yemen)', 'ar'),
  Language('ar-MR', 'Arabic (Mauritania)', 'ar'),
  Language('bn', 'Bengali', 'bn'),
  Language('hi', 'Hindi', 'hi-mr-ur'),
  Language('mr', 'Marathi', 'hi-mr-ur'),
  Language('ur', 'Urdu', 'hi-mr-ur'),
  Language('id', 'Indonesian', 'id-ms'),
  Language('ms', 'Malay', 'id-ms'),
  Language('tr', 'Turkish', 'tr-az'),
  Language('az', 'Azerbaijani', 'tr-az'),
  Language('zh-Hans', 'Chinese (Simplified)', 'zh'),
  Language('zh-Hant', 'Chinese (Traditional)', 'zh'),
  Language('yue', 'Cantonese', 'yue'),
  Language('ja', 'Japanese', 'ja'),
  Language('ja-Hira', 'Japanese (Hiragana)', 'ja'),
  Language('ja-Kana', 'Japanese (Katakana)', 'ja'),
  Language('ko', 'Korean', 'ko'),
  Language('vi', 'Vietnamese', 'vi'),
  Language('th', 'Thai', 'th-lo'),
  Language('lo', 'Lao', 'th-lo'),
  Language('my', 'Burmese', 'my'),
  Language('km', 'Khmer', 'en-km'),
  Language('fa', 'Persian', 'fa'),
  Language('gu', 'Gujarati', 'gu-bn-pa-si-or-as'),
  Language('pa', 'Punjabi', 'gu-bn-pa-si-or-as'),
  Language('si', 'Sinhala', 'gu-bn-pa-si-or-as'),
  Language('or', 'Odia', 'gu-bn-pa-si-or-as'),
  Language('as', 'Assamese', 'gu-bn-pa-si-or-as'),
  Language('ta', 'Tamil', 'ta-te-kn-ml'),
  Language('te', 'Telugu', 'ta-te-kn-ml'),
  Language('kn', 'Kannada', 'ta-te-kn-ml'),
  Language('ml', 'Malayalam', 'ta-te-kn-ml'),
  Language('pl', 'Polish', 'pl-cs-sk'),
  Language('cs', 'Czech', 'pl-cs-sk'),
  Language('sk', 'Slovak', 'pl-cs-sk'),
  Language('bg', 'Bulgarian', 'bg-sr-hr-bs-sl-mk'),
  Language('sr', 'Serbian (Cyrillic)', 'bg-sr-hr-bs-sl-mk'),
  Language('sr_latn', 'Serbian (Latin)', 'bg-sr-hr-bs-sl-mk'),
  Language('hr', 'Croatian', 'bg-sr-hr-bs-sl-mk'),
  Language('bs', 'Bosnian', 'bg-sr-hr-bs-sl-mk'),
  Language('sl', 'Slovenian', 'bg-sr-hr-bs-sl-mk'),
  Language('mk', 'Macedonian', 'bg-sr-hr-bs-sl-mk'),
  Language('ro', 'Romanian', 'ro-sq'),
  Language('sq', 'Albanian', 'ro-sq'),
  Language('hu', 'Hungarian', 'hu-fi-et'),
  Language('fi', 'Finnish', 'hu-fi-et'),
  Language('et', 'Estonian', 'hu-fi-et'),
  Language('nl', 'Dutch', 'nl-sv-no-da-is-af'),
  Language('sv', 'Swedish', 'nl-sv-no-da-is-af'),
  Language('no-Bokmål', 'Norwegian (Bokmål)', 'nl-sv-no-da-is-af'),
  Language('no-Nynorsk', 'Norwegian (Nynorsk)', 'nl-sv-no-da-is-af'),
  Language('da', 'Danish', 'nl-sv-no-da-is-af'),
  Language('is', 'Icelandic', 'nl-sv-no-da-is-af'),
  Language('af', 'Afrikaans', 'nl-sv-no-da-is-af'),
  Language('el', 'Greek', 'el'),
  Language('he', 'Hebrew', 'he'),
  Language('ka', 'Georgian', 'ka-hy'),
  Language('hy', 'Armenian', 'ka-hy'),
  Language('kk', 'Kazakh', 'kk-ky'),
  Language('ky', 'Kyrgyz', 'kk-ky'),
  Language('lt', 'Lithuanian', 'lt-lv'),
  Language('lv', 'Latvian', 'lt-lv'),
  Language('ku-Kurmanji', 'Kurdish (Kurmanji)', 'ku'),
  Language('ku-Sorani', 'Kurdish (Sorani)', 'ku'),
  Language('tt', 'Tatar', 'tt-ba'),
  Language('ba', 'Bashkir', 'tt-ba'),
  Language('uz-Latn', 'Uzbek (Latin)', 'uz'),
  Language('uz-Latin-Russian', 'Uzbek (mixed)', 'uz'),
  Language('uz-Cyrl', 'Uzbek (Cyrillic)', 'uz'),
  Language('mn', 'Mongolian', 'mn'),
  Language('tg', 'Tajik', 'tg'),
  Language('tk', 'Turkmen', 'tk'),
  Language('am', 'Amharic', 'am'),
  Language('be', 'Belarusian', 'be'),
];

/// Finds a language by [code]. A plain code such as `zh` gives the first of
/// its variants.
Language languageOf(String code) => languages.firstWhere(
  (language) => language.code == code,
  orElse: () => languages.firstWhere(
    (language) => language.code.split(RegExp('[-_]')).first == code,
    orElse: () => throw ArgumentError.value(code, 'code', 'Unknown language'),
  ),
);
