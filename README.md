# ReadZen

An offline ebook reader for Android with a focus lens, daily reading goals, calm
breaks, reading aloud and reading practice. English and Dutch.

ReadZen has no account, adverts or tracking, and release builds have no internet
permission. Books, notes, recordings and statistics stay on the phone.

## Features

- Import books without DRM: EPUB 2 and 3, Kindle (MOBI, PRC, AZW and AZW3), FB2, HTML and TXT.
- Import a book again after an update to have its chapters read anew. Your place and notes stay.
- Import a whole folder with its subfolders. Books get a category from the subfolder, or
  from the genre in the file. Categories can be renamed, merged and deleted later.
- A suggested reading strategy for each book: reading mode, session length and days needed.
- A focus lens as a soft window of 1 to 7 lines, a single line or a ruler. It moves by
  tapping, dragging, the step buttons, reading aloud or at a set pace. Its settings are
  kept for each book, and it never changes the page layout.
- Pages that fit the screen, without cut lines. Turn them by swiping, by tapping the edges,
  with a keyboard or with the volume buttons, also from one chapter into the next.
- Search in a book, highlights with notes, and a way back after following a link.
- Meanings of English words in English books, with examples and pronunciation, without internet.
- Look up or translate selected text in an app that is on the phone, or send it to an AI app
  with a ready question: explain it as if I am 5, as if I am 12, or in plain words.
- The time left in the chapter, at your own reading pace.
- Five reading palettes, text size up to 200%, spacing, margins, notes and bookmarks.
- A library as covers or a list, sorted by last read, title, author or progress.
- A reading course: eight short lessons and a speed test with questions. Speed is always shown
  together with understanding, and no wonders are promised.
- Pace training in your own books: the lens moves at a set pace, and the next round follows
  from how well you understood the text.
- Skimming: the first sentence of each paragraph stands out. It does not count as reading.
- Daily goals in estimated words or active minutes, with streaks and history.
- Alert and Training modes: voluntary sprints, recall questions and alertness ratings.
- Eye rest, movement and breathing breaks, and six full-screen nature retreats with
  softly moving water, leaves, mist, light or stars and optional ambient sound.
- Reading aloud with voices installed on the phone, or with natural voices you add yourself.
  Online voices are never used.
- Practise aloud: record a paragraph and compare it with the text on the phone.

## Natural voices

Settings → Read aloud → *Get natural voices* opens the download in the browser: one file of
129 MB, `sherpa-onnx-supertonic-3-tts-int8-2026-05-11.tar.bz2`, from the
[sherpa-onnx releases](https://github.com/k2-fsa/sherpa-onnx/releases/tag/tts-models). Then choose
*Add the downloaded file*. It holds ten voices for 31 languages, including English and Dutch, and
speaks without internet. Only this exact file is accepted. It is not part of ReadZen: it is
[Supertonic 3](https://huggingface.co/Supertone/supertonic-3) under the OpenRAIL-M licence, which
does not allow harmful use. The marking of spoken words is an estimate with these voices.

## Speech model for reading feedback

Recording works immediately. Feedback needs a speech model, which is not included.
Import a Whisper model prepared for [sherpa-onnx](https://k2-fsa.github.io/sherpa/onnx/pretrained_models/whisper/index.html)
in Settings, as a `.tar.bz2` or `.zip` file. Multilingual models (such as tiny, base
or small) support English and Dutch. Names ending in `.en` support English only.
Compare the SHA-256 value shown during import with the publisher's.

## Limitations

- The dictionary is English only. It lacks most names and small words such as "the".
- ReadZen has no translation or AI of its own. It hands the text to another app,
  which shows the answer and may use the internet.
- A selection or highlight stays within one page.
- No PDF or KFX (the newest Kindle format), no books with DRM, and no publisher styling.
- Pictures next to an HTML file are not imported.
- Android does not let apps read the top level of the storage or the Download folder itself.
  Put the books in a folder inside it, such as `Download/Books`.
- TXT files hold no genre, so their category comes from the folder, or is "Other".
- A strategy is an estimate from length, sentence difficulty (LIX), category and pace.
- The speed test uses ten short texts. Once you know them all, a result says less. In pace
  training, understanding is your own judgement.
- Words and pace are estimates from the lines moved through, not proof of reading.
- Feedback is a reading accuracy and fluency estimate. It does not judge pronunciation.
- ReadZen gives no medical advice and does not measure alertness.
- Reading aloud pauses when the app goes to the background.

## Build

Flutter 3.50 or later and the Android SDK are needed. The minimum is Android 7.0 (API 24).

```sh
flutter pub get
flutter analyze
flutter test
flutter test integration_test/app_test.dart -d <device>
flutter build apk --release --split-per-abi
```

Do not run tests and a release build at the same time, as both write to `build/`.

After changing database tables, run `dart run build_runner build`. The database
version must then be raised, with a migration and a test for it.

To sign releases, create `android/key.properties` with `storeFile`, `storePassword`,
`keyAlias` and `keyPassword`. It is ignored by Git. Without it, release builds use the
debug key and must not be distributed.

To build for Google Play, follow [the publishing guide](GooglePlay/README.md).

## Licence

ReadZen is free software under the [GNU GPL, version 3](LICENSE). The fonts and the pictures
of the scenes keep their own terms: see [the assets](docs/ASSETS.md). ReadZen collects no
data: see the [privacy policy](docs/PRIVACY.md).

See [the plan](plan/IMPLEMENTATION.md), [the assets](docs/ASSETS.md) and
[the test report](docs/TESTING.md).
