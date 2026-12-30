# Test cases

What Shono makes of people speaking six languages. Every row is the output of
[`languages_test.dart`](../example/integration_test/languages_test.dart), with nothing left out.

## Results

Wrong words out of all words, for three clips per language:

| Language | iPhone 17 Pro simulator, iOS 26.5 | Android 16 emulator | Language detected |
|---|---|---|---|
| English | 5 of 55 | 5 of 55 | English, 93% sure |
| Bengali | 6 of 49 | 6 of 49 | Bengali, 96% sure |
| Arabic | 0 of 45 | 0 of 45 | Arabic, 94% sure |
| Hindi | 6 of 62 | 6 of 62 | Hindi, 96% sure |
| Urdu | 3 of 67 | 3 of 67 | Urdu, 70% sure |
| Spanish | 1 of 51 | 1 of 51 | Spanish, 98% sure |
| **Total** | **21 of 329** | **21 of 329** | |

Three clips are too few to measure accuracy. For that, see the
[word error rates](../README.md#accuracy). These show what to expect, and catch a language that stops working.

## What is tested

| Case | Input | Passes when |
|---|---|---|
| File | WAV and M4A, `transcribeFile` | the transcript is final, and fewer than 40% of a language's words are wrong |
| Live audio | the first clip of each language in pieces of 100 ms, `transcribe` | the transcript is final, and fewer than half of the words are wrong |
| Detection | the first clip of each language, `detectFile` among the six | the language is right |

A word counts as wrong when it is missed, added or written differently. Capitals, punctuation and Arabic vowel marks do
not count. Other spellings do, so some of the "mistakes" below are correct: टेलीविजन and टेलीविज़न, for example, or কী-বোর্ড and কীবোর্ড.

The clips come from the [FLEURS](https://huggingface.co/datasets/google/fleurs) test set and were chosen
[by a fixed rule](../example/assets/speech/README.md), not by result.

## Every clip

### English

**en_1.wav**, 1 of 19 words wrong

<table>
<tr><td>Said</td><td>However, due to the slow communication channels, styles in the west could lag behind by 25 to 30 year.</td></tr>
<tr><td>Shono</td><td>However, due to the slow communication channels. Styles in the West could lag behind by 25 to 30 years.</td></tr>
</table>

**en_2.m4a**, 3 of 21 words wrong

<table>
<tr><td>Said</td><td>All nouns, alongside the word Sie for you, always begin with a capital letter, even in the middle of a sentence.</td></tr>
<tr><td>Shono</td><td>All nouns alongside the world's safe for you always begin with a capital letter even in the middle of a sentence.</td></tr>
</table>

**en_3.m4a**, 1 of 15 words wrong

<table>
<tr><td>Said</td><td>The cabbage juice changes color depending on how acidic or basic (alkaline) the chemical is.</td></tr>
<tr><td>Shono</td><td>The cabbage juice changes color depending on how acidic, basic alkaline the chemical is.</td></tr>
</table>

### Bengali

**bn_1.wav**, 3 of 17 words wrong

<table>
<tr><td>Said</td><td>একজন শুধুমাত্র আশ্চর্য হতে পারে এই ভেবে যে যখন নতুন কিছু আসে তখন কী-বোর্ড কীরকম হবে।</td></tr>
<tr><td>Shono</td><td>একজন শুধুমাত্র আশ্চর্য হতে পারে এই ভেবে যে যখন নতুন কিছু আসে তখন কীবোর্ড কী রকম হবে।</td></tr>
</table>

**bn_2.m4a**, 0 of 19 words wrong

<table>
<tr><td>Said</td><td>দুটি পয়েন্টের মাঝে দুজন ড্রাইভার এবং তাদের যানের মধ্যে যে চলন ও কথাবার্তা চলে সেই বিদ্যাকেই ট্রাফিক ফ্লো বলে।</td></tr>
<tr><td>Shono</td><td>দুটি পয়েন্টের মাঝে দুজন ড্রাইভার এবং তাদের যানের মধ্যে যে চলন ও কথাবার্তা চলে সেই বিদ্যাকেই ট্রাফিক ফ্লো বলে।</td></tr>
</table>

**bn_3.m4a**, 3 of 13 words wrong

<table>
<tr><td>Said</td><td>পুলিশ সুপার চন্দ্র শেখর সোলঙ্কি জানিয়েছিলেন, অভিযুক্তরা মুখ ঢাকা অবস্থায় আদালতে হাজির হয়েছিল।</td></tr>
<tr><td>Shono</td><td>পুলিশ সুপার চন্দ্রশেখর সোলস্কি জানিয়েছিলেন অভিযুক্তরা মুখ ঢাকা অবস্থায় আদালতে হাজির হয়েছিল।</td></tr>
</table>

### Arabic

**ar_1.wav**, 0 of 15 words wrong

<table>
<tr><td>Said</td><td dir="rtl">تشكلت في المحيط الأطلسي اليوم عاشر عاصفة مُسماة لموسم الأعاصير الأطلسية، العاصفة شبه الاستوائية جيري.</td></tr>
<tr><td>Shono</td><td dir="rtl">تشكلت في المحيط الأطلسي اليوم عاشر عاصفة مسماة لموسم الأعاصير الأطلسية، العاصفة شبه الاستوائية جيري.</td></tr>
</table>

**ar_2.m4a**, 0 of 18 words wrong

<table>
<tr><td>Said</td><td dir="rtl">نصنع بيوتنا وملابسنا من النباتات . معظم الطعام الذي نتناوله من النباتات كذلك. بدون النباتات، لا يمكن للحيوانات البقاء.</td></tr>
<tr><td>Shono</td><td dir="rtl">نصنع بيوتنا وملابسنا من النباتات، معظم الطعام الذي نتناوله من النباتات كذلك، بدون النباتات، لا يمكن للحيوانات البقاء.</td></tr>
</table>

**ar_3.m4a**, 0 of 12 words wrong

<table>
<tr><td>Said</td><td dir="rtl">إن عرض الصوت والضوء الهرمي واحد من أمتع الأشياء الموجودة بالمنطقة للأطفال.</td></tr>
<tr><td>Shono</td><td dir="rtl">إن عرض الصوت والضوء الهرمي واحد من أمتع الأشياء الموجودة بالمنطقة للأطفال.</td></tr>
</table>

### Hindi

**hi_1.wav**, 0 of 24 words wrong

<table>
<tr><td>Said</td><td>कुछ अणुओं में अस्थिर केंद्रक होता है, जिसका मतलब यह है कि उनमें थोड़े या बिना किसी झटके से टूटने की प्रवृत्ति होती है,</td></tr>
<tr><td>Shono</td><td>कुछ अणुओं में अस्थिर केंद्रक होता है जिसका मतलब यह है कि उनमें थोड़े या बिना किसी झटके से टूटने की प्रवृत्ति होती है.</td></tr>
</table>

**hi_2.m4a**, 3 of 12 words wrong

<table>
<tr><td>Said</td><td>टेलीविजन रिपोर्टों में प्लांट से निकलने वाला सफेद धुआँ दिखाया गया है।</td></tr>
<tr><td>Shono</td><td>टेलीविज़न रिपोर्टों में प्लांट से निकलने वाला सफ़ेद धुआं दिखाया गया है.</td></tr>
</table>

**hi_3.m4a**, 3 of 26 words wrong

<table>
<tr><td>Said</td><td>अपनी सरकार के अलावा आप अन्य देशों की सरकारों की सलाह ले सकते हैं. हालाँकि, उनकी सलाह उनके नागरिकों को ध्यान में रखकर दी जाती हैं.</td></tr>
<tr><td>Shono</td><td>अपनी सरकार के अलावा अन्य देशों की सरकारों की सलाह ले सकते हैं, हालांकि उनकी सलाह उनके नागरिकों को ध्यान में रखकर दी जाती है.</td></tr>
</table>

### Urdu

**ur_1.wav**, 2 of 20 words wrong

<table>
<tr><td>Said</td><td dir="rtl">فلپائنی فوٹوگرافروں کے ساتھ چھےاغوا شدگان کو جلد رہا کر دیا گیا تھا، جِن میں بچّے اور بُوڑھے شامل تھے۔</td></tr>
<tr><td>Shono</td><td dir="rtl">فلپائنی فوٹوگرافروں کے ساتھ چھ اغوا شدگان کو جلد رہا کر دیا گیا تھا جن میں بچے اور بوڑھے شامل تھے۔</td></tr>
</table>

**ur_2.m4a**, 1 of 14 words wrong

<table>
<tr><td>Said</td><td dir="rtl">اکتوبر میں شروع ہونے والے حکومت مخالف مظاہروں پر مارٹیلی کا ردعمل کمیشن تھا۔</td></tr>
<tr><td>Shono</td><td dir="rtl">اکتوبر میں شروع ہونے والے حکومت مخالف مظاہروں پر مارٹلی کا ردعمل کمیشن تھا۔</td></tr>
</table>

**ur_3.m4a**, 0 of 33 words wrong

<table>
<tr><td>Said</td><td dir="rtl">ہسپتال نے انفیکشن پر قابو پانے کے لیے پروٹوکول کی تقلید کی ہے، جس میں مریض کو دیگر سے علیحدہ کرنا شامل ہے تاکہ دیگر افراد کے ممکنہ انفیکشن سے بچا جا سکے۔</td></tr>
<tr><td>Shono</td><td dir="rtl">ہسپتال نے انفیکشن پر قابو پانے کے لیے پروٹوکول کی تقلید کی ہے جس میں مریض کو دیگر سے علیحدہ کرنا شامل ہے تاکہ دیگر افراد کے ممکنہ انفیکشن سے بچا جا سکے۔</td></tr>
</table>

### Spanish

**es_1.wav**, 0 of 22 words wrong

<table>
<tr><td>Said</td><td>Fue tanta la cantidad de gente que se concentró, que no todos pudieron acceder al funeral en la Plaza de San Pedro.</td></tr>
<tr><td>Shono</td><td>Fue tanta la cantidad de gente que se concentró que no todos pudieron acceder al funeral en la plaza de San Pedro.</td></tr>
</table>

**es_2.m4a**, 0 of 15 words wrong

<table>
<tr><td>Said</td><td>Esto parece tener sentido, ya que en la Tierra no se percibe su movimiento, ¿cierto?</td></tr>
<tr><td>Shono</td><td>Esto parece tener sentido, ya que en la tierra no se percibe su movimiento, ¿cierto?</td></tr>
</table>

**es_3.m4a**, 1 of 14 words wrong

<table>
<tr><td>Said</td><td>Carpanedo participó en dos carreras individuales del campeonato aparte de la competencia del miércoles.</td></tr>
<tr><td>Shono</td><td>Carpaneo participó en dos carreras individuales del campeonato, aparte de la competencia del miércoles.</td></tr>
</table>

## Run them yourself

```sh
cd example
flutter test integration_test/languages_test.dart -d <device>
```

It downloads about 170 MB of models the first time. To watch the captions appear instead:

```sh
flutter run -t lib/demo.dart -d <device>
flutter run -t lib/demo.dart -d <device> --dart-define=LANGUAGE=bn
```

To add a language, put its clips in `example/assets/speech/`, list them in `clips.json`, and add the code to the test.
