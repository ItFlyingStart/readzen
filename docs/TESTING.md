# Test report, version 1.7.0

Date: 30 December 2026. Device: Android 16 emulator (x86_64, 1080×2400; earlier checks at 1280×2856). No physical phone was available.

## Passed

- `flutter analyze`: no issues.
- `flutter test`: 171 tests for parsing, layout, reading statistics, goals, streaks, sprints,
  narration, folder import, categories, strategies, speech model import, recordings, database and screens. Every screen fits in
  English and Dutch, at 200% text and in landscape. Colour contrast, button sizes and button
  names are checked in the dark and light theme. To save a picture of every screen, set
  `SCREENSHOTS` to an existing folder and run `test/widget/looks_test.dart`.
  The lens is tested for its place, taps, dragging, timed movement, pausing, chapter ends,
  speech and settings of older versions. The moving scenes are rendered to check that they
  move, repeat without a jump and never flash, that the waterfall falls down its curve, that waves come towards the viewer and that the sea runs up the beach and back. Set `SCENES` to a folder to save frames.
  Pages are tested to hold every line once and whole, at several sizes, and a library of database version 1 is upgraded.
- `integration_test`: import, read, restart and resume with a real database. Offline
  speech with word positions, looping sound, free space and microphone recording.
- By hand on the emulator: import with the Android file picker, focus lens, forced stop and
  resume at the same line, narration pausing in the background, folder import with subfolders and a
  damaged file, using a strategy, a retreat whose controls hide by themselves, recording and its automatic
  deletion, retreat with sound, Dutch at 130% text, a folder with MOBI, PRC, AZW, AZW3, FB2 and
  HTML files, and a link inside a MOBI book.
- By hand with a real novel, in 1.5.0: upgrading from 1.4.1 with a book and a bookmark, turning pages,
  scrolling away and reopening at the same place, search, highlighting, the app chooser for
  looking up a word, returning after a jump, and opening a book right after import.
- By hand with the same novel, in 1.6.0: fast and slow swipes, into the next chapter and back,
  search and reopening on the same page.
- By hand in 1.7.0, with a generated EPUB: a contents page without the page numbers of the printed
  book, several chapters in one file, and their names in the contents. Also the new icon on the launcher.
- One public-domain novel from Project Gutenberg as MOBI and as AZW3. Both gave the same
  words, all chapter names, the cover, and links that lead to the right place.
- Release APKs request `RECORD_AUDIO` but neither `INTERNET` nor `ACCESS_NETWORK_STATE`.
  Logs contained no book text.

## Not yet verified

- Speech recognition with a real model. Import and scoring are tested with small stand-in
  files and a fake recognizer. Accuracy, speed, memory and battery use are unknown.
- Repairing the chapters of a book from an older version is tested with stored data, not with a real book.
- Smoothness and battery use of the moving scenes on a phone.
- A physical phone: speed on slow devices, sound quality, vibration, calls and headsets.
- Android 7 to 15, and a manual pass with TalkBack.
- A Dutch voice. The emulator had none, so only the missing-voice message applies there.
- Books from stores and converters. Apart from the novel above, tests use
  generated books. No real FB2 file, and no real Kindle file with Huffman compression or
  with pictures in the text, has been tried yet.
- Folders with hundreds of books, and folders in cloud storage apps.
- Volume buttons for turning pages, and looking up a word in a real dictionary app.
