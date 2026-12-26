# Test report, version 1.2.0

Date: 26 December 2026. Device: Android 16 emulator (x86_64, 1280×2856). No physical phone was available.

## Passed

- `flutter analyze`: no issues.
- `flutter test`: 108 tests for parsing, layout, reading statistics, goals, streaks, sprints,
  narration, folder import, categories, strategies, speech model import, recordings, database and screens. Every screen fits in
  English and Dutch, at 200% text and in landscape. Colour contrast, button sizes and button
  names are checked in the dark and light theme. To save a picture of every screen, set
  `SCREENSHOTS` to an existing folder and run `test/widget/looks_test.dart`.
- `integration_test`: import, read, restart and resume with a real database. Offline
  speech with word positions, looping sound, free space and microphone recording.
- By hand on the emulator: import with the Android file picker, focus lens, forced stop and
  resume at the same line, narration pausing in the background, folder import with subfolders and a
  damaged file, using a strategy, a retreat whose controls hide by themselves, recording and its automatic
  deletion, retreat with sound, Dutch at 130% text.
- Release APKs request `RECORD_AUDIO` but neither `INTERNET` nor `ACCESS_NETWORK_STATE`.
  Logs contained no book text.

## Not yet verified

- Speech recognition with a real model. Import and scoring are tested with small stand-in
  files and a fake recognizer. Accuracy, speed, memory and battery use are unknown.
- A physical phone: speed on slow devices, sound quality, vibration, calls and headsets.
- Android 7 to 15, and a manual pass with TalkBack.
- A Dutch voice. The emulator had none, so only the missing-voice message applies there.
- A wide range of commercial EPUB files. Tests use generated books.
- Folders with hundreds of books, and folders in cloud storage apps.
- Real italic letters in books. Lora is bundled upright, so italics are slanted by the phone.
- Database migration. Version 1 has nothing to migrate from.
