# ReadZen implementation plan

Source: `plan/ReadZen/` (README v5, docs 01–12, design 01–08). Status on 2026-12-26: specification only. There is no app code, no commits, and the GitHub remote is empty.

## 1. What we are building

An offline-first Android ebook reader in Flutter, with English and Dutch UI. It has a movable focus lens, daily word goals, alert sprints, Zen breaks, offline narration, and later a read-aloud practice mode (Speak).

Three parts carry most of the risk, so the plan settles each one with a short prototype first:

| Risk | Why | Settled in |
|---|---|---|
| Line geometry and stable positions | Lens, bookmarks, goals, narration and Speak all depend on them | M0 |
| Offline Dutch and English voices | Depends on the phone's TTS engine, not on our code | M7 |
| On-device speech recognition | Speed, memory and Dutch quality are unknown | M9 |

## 2. Conflicts in the source documents, and how this plan resolves them

Rule: README v5 decides scope, the numbered docs decide detail.

| Conflict | Resolution |
|---|---|
| README says "preserve existing implementation" and starts from an "existing reader" | Nothing exists. We build docs 01–04 first, then Alert, Zen, narration and Speak. |
| Mockups show 4 tabs (Home, Library, Goals, Insights); doc 03 adds Zen; README has one Progress screen | 4 tabs: **Home, Library, Zen, Progress**. Progress combines Goals and Insights. Settings opens from Home. Speak opens from the reader. |
| Docs 07 and 08 say no microphone; Speak needs one | No microphone permission until M8. Even then only Speak uses it. |
| README forbids network calls but allows model downloads | Release builds have **no INTERNET permission**. Speech models are imported from a local file. In-app download is a later, separate decision. |
| `BreakEvent` is defined differently in docs 02 and 08; sessions differ between README and doc 02 | One `BreakEvent` (doc 08 version, nullable session). One `ReadingSession` with a `mode` column. Speak and listening have their own session tables. |
| README stores recordings "private by default" with configurable retention, but gives no default | Default: a recording is deleted when the user leaves the result, unless they press Save. |
| README lists data export in Settings; docs 01 and 04 place it later | Export waits until M10. Deletion ships in M4. |
| Design 08 uses slightly different colours from doc 03 | Doc 03 tokens win. |

## 3. Technical decisions

**Toolchain.** Flutter 3.50.4 / Dart 3.14.4 (installed; `flutter doctor` reports no issues). minSdk 24, targetSdk 36 (Flutter defaults).

**Packages.** Versions checked on pub.dev on 2026-12-26.

| Purpose | Package | Added in |
|---|---|---|
| State, routing | flutter_riverpod 3.5.0, go_router 18.2.1 | M0 |
| Database | drift 2.36.0, drift_flutter 0.3.1 | M0 |
| EPUB parsing | archive 4.8.0, xml 7.4.0, html 0.15.8 | M0 |
| Import | file_picker 13.6.3 | M1 |
| Charts | fl_chart 1.3.2 | M3 |
| Ambient audio, audio focus | just_audio 0.10.6, audio_session 0.2.4 | M6 |
| Narration | flutter_tts 4.2.5 | M7 |
| Recording | record 7.2.0 | M8 |
| Speech recognition | sherpa_onnx 2.0.4 (first candidate) | M9 |

**We write our own EPUB renderer.** The lens needs exact line boxes and stable text offsets, which a generic EPUB widget should not be assumed to provide (doc 06 says the same). `epubx` was last released in 2023. Supported content: headings, paragraphs, emphasis, lists, quotes, links and images. Publisher CSS is mostly ignored in favour of the reader's own typography.

**Text position is the backbone.** On import, each chapter becomes a list of blocks plus one normalized plain-text string, and that string is stored. Every position is `(chapterId, UTF-16 offset)` into it. A later parser change therefore cannot move existing bookmarks. Pixels, pages and line numbers are never stored.

**The lens is painted, not laid out.** Dimming and highlight are drawn over the text using line boxes from the laid-out paragraphs, so moving the lens cannot shift text. Optional enlargement is a separate magnified overlay.

**Goal counting.** Reading produces offset ranges, never raw scroll distance.
- Lens on: a line counts when the lens moves on from it in sequence. A jump does not count the skipped text.
- Lens off: visible text counts only after enough active time has passed to read it.
- Ranges are merged per book and local day, then words are counted. Rereading on the same day adds nothing; rereading on another day counts again.
- Each range keeps the local date on which it was recorded. A later timezone change does not rewrite history.
- The ceiling for plausible speed starts at 600 words per minute and is one constant, to be tuned in M3.

**One owner for "is the user actively reading".** A single `ActiveReadingClock` (monotonic, injectable) feeds sessions, sprints and break reminders. It stops on background, pause, break and inactivity. Narration and breaks never drive it.

**Layers.** UI → Riverpod controllers → pure Dart domain services → repositories → Drift and private files. Domain code does not import Flutter, so most rules can be tested quickly without a device.

```
lib/
  core/      database, storage, privacy, localization, theme, time
  features/  library, reader, focus, goals, progress, alert, zen, narration, speak, settings
  engines/   tts, asr, assessment     (interfaces, adapters and fakes)
assets/      brand, retreats, categories, manifest
test/  integration_test/  test_corpus/   (public-domain or self-made books only)
```

## 4. Milestones

Each milestone ends with a working app, green `flutter analyze` and `flutter test`, a Drift migration test when the schema changes, and all new text in both ARB files. Size is relative (S, M, L). M4 is the first version worth using daily.

### M0. Foundation and layout prototype (M)
- Create the Flutter project (Android only), strict lints, theme tokens, routing, ARB files, empty Drift database.
- Set `allowBackup=false`, no INTERNET permission in the release manifest, `.gitignore` for keys, `.env` and local config.
- Build a small test corpus: simple EPUB, styled EPUB, long chapter, Dutch text, mixed right-to-left text, malformed and DRM-marked files, UTF-8 and Windows-1252 TXT.
- Prototype: EPUB → blocks → line boxes → offset, and back.
- **Exit gate:** the same text stays selected after changing font size, width and rotation, on every corpus file; a long chapter scrolls smoothly in profile mode. If this fails, revisit the renderer before going further.

### M1. Library and reader (L)
- Import through the Android picker: copy to private storage, parse, then commit in one transaction. A failed import leaves nothing behind.
- Import safety: limit on unpacked size and file count, reject unsafe paths, strip scripts, ignore remote resources, reject DRM with a clear message, detect duplicates by hash.
- Library grid with covers, generated fallback cover, search, categories, metadata editing, and delete with confirmation.
- Reader: chapters, fonts, line spacing, themes, bookmarks, notes, resume. Position is saved during reading and on background.
- Home with "continue reading".
- **Exit:** import → read → kill app → reopen at the same sentence. Malformed files show a useful message. Delete removes files and rows.

### M2. Focus lens (M)
- Tap, drag, and up/down buttons; radius 0–3; tint, dimming, size; a visible marker that does not rely on colour; lens off.
- Keeps the focused line in view and stops at chapter boundaries.
- Auto-advance only on request; pauses on touch and background; stops at chapter end; respects reduced motion.
- **Exit:** no text movement when the lens moves; correct line after reflow; fully operable with TalkBack.

### M3. Goals and progress (M)
- `ActiveReadingClock`, sessions, range merging, word counting, daily totals, streak.
- Goal in words (default 1,000) or minutes. Goal changes apply from that day on and do not alter past days.
- Progress screen: today, week, active minutes, pace (short sessions excluded), completion; everything labelled as an estimate.
- **Exit:** tests for rereading, skipping, midnight, timezone and daylight-saving changes, background time, and process death.

### M4. First usable release (M)
- Complete EN/NL review, large text, contrast, landscape, light and dark, app icon, performance pass, signed release build.
- Data management: delete reading history, delete everything.
- **Exit:** the whole flow works in airplane mode; no clipped UI at 200% text; the release APK contains no INTERNET or RECORD_AUDIO permission.

### M5. Alert and Training modes (M)
- Zen, Alert, Training selector, remembered per book; switching keeps position and goal accounting.
- Sprints of 3–30 minutes or a word target; states idle, running, paused, completed; recoverable after process death; never resumes by itself.
- Checkpoints at sentence boundaries: recall, note, understood / unsure, skip, disable.
- Optional gentle haptics, off by default.
- Optional alertness rating, editable and deletable. "Sleepy" offers a simple 2-minute break timer (M6 extends it), a shorter sprint, or stopping; "very sleepy" recommends rest.
- Alertness patterns only after at least 5 rated sessions, worded as associations.
- Builds the shared sentence splitter (EN/NL abbreviations) that narration and Speak reuse.
- **Exit:** acceptance list in doc 07.

### M6. Zen breaks and retreats (M)
- Opt-in reminder after 20 active minutes (configurable), with snooze, dismiss and disable, and no repeated nagging.
- Eye rest, blink, eyes closed, movement and breathing. Eye rest is a plain dark countdown that asks the user to look away.
- Six retreats with still images first, then one ambient loop. Timer, pause, mute, volume, and a neutral screen when media is missing.
- A break pauses the clock, sprint and lens, and returns to the exact position and mode.
- **Exit:** acceptance list in doc 08, including audio interruptions and headphones on a real phone.

### M7. Offline narration (L)
- Prototype first on a real phone: voice discovery, offline flag, progress callbacks, pause behaviour, for both languages.
- `LocalTts` interface with a flutter_tts adapter and a fake. Network voices are filtered out. A missing voice shows installation help, never a silent fallback.
- Sentence chunks mapped to chapter offsets; stale callbacks are ignored using a generation token; pause falls back to restarting the sentence.
- Player: play, pause, stop, previous and next sentence, repeat, speed, voice. The lens follows the sentence, and the word only where callbacks prove reliable.
- Listening time is separate and does not count toward word goals. Foreground only; screen-off playback is deferred.
- **Exit:** acceptance list in doc 11, in airplane mode on a real phone.

### M8. Speak: recording (M)
- Select paragraph → hear reference → consent → record → replay → keep or delete.
- Visible recording indicator and waveform. The microphone stops on cancel, background, call or leaving the screen.
- Private storage, retention setting, delete one or all, low-storage handling.
- **Exit:** microphone is active only while recording is visible; denying permission leaves normal reading unaffected; deleted audio is gone from disk.

### M9. Speak: reading feedback (L)
- Benchmark first, on the target phone and in both languages: sherpa_onnx and whisper.cpp, tiny and base multilingual models. Record speed, peak memory, battery, heat, size and word error rate, then choose.
- Model import from a local file, with checksum, licence, language, version, size and free-space checks, plus removal.
- `SpeechRecognizer` runs off the UI thread and can be cancelled.
- Word alignment (omission, substitution, repetition), pace and pauses. Results are labelled "reading accuracy and fluency estimate"; low-confidence words are marked uncertain, using icons and text as well as colour.
- **Exit:** every marked word traces back to the reference and transcript; tests with noise, accents, short clips and interruptions; clear message for unsupported languages.
- **Stop option:** if neither engine is good enough, ship M8 without analysis.

### M10. Research and later options
- Phoneme feedback: research only. It ships only if validated for English and Dutch separately.
- Later: comprehension questions, vocabulary, achievements, backup and export, PDF with selectable text, background narration, retreat video.

Order: M0 → M1 → M2 → M3 → M4 is fixed. After that M5, M6 and M7 can be reordered, except that the sentence splitter moves with whichever of M5 and M7 comes first. M8 needs M7; M9 needs M8.

## 5. Data model

Tables are added in the milestone that needs them, each with a migration.

| Milestone | Tables |
|---|---|
| M1 | Book (including language and content hash), Chapter, ReadingPosition, Bookmark, Note, Category, ReaderSettings |
| M3 | ReadingSession (including mode), ReadRange (including local date), DailyGoal, DailyProgress |
| M5 | Sprint, Checkpoint, AlertnessCheck, BreakEvent |
| M6 | BreakSettings (retreats are a bundled manifest, not a table) |
| M7 | NarrationPreferences, ListeningSession |
| M8 | SpeakSession, Recording |
| M9 | Assessment, InstalledModel |

`DailyProgress` is calculated from `ReadRange` and `ReadingSession` while the book exists. Deleting a book removes its content, positions, notes and recordings. Daily totals stay unless the user also deletes reading history, so a streak does not vanish with a book; the deleted book's share is first frozen into the daily totals, without a link to the book.

## 6. Testing

| Level | Covers | When |
|---|---|---|
| Unit | Parser, offsets, range merging, word counting, streaks, sprint and narration states, alignment | Every commit |
| Widget | Reader controls, lens, goal editor, both languages, 200% text, semantics labels | Every commit |
| Migration | Each schema version to the latest | Every schema change |
| Integration (emulator) | Import → read → restart → resume; background; low storage; large book | Every milestone |
| Real phone | TalkBack, offline voices, audio focus, headphones, microphone, speed, heat | M4 and M6–M9 |

Emulators are available on this machine, but no physical phone was connected when this plan was written. M7 and M9 cannot be finished without one. Anything not tested on a phone is reported as unverified.

Automatic privacy check on each release build: inspect the merged manifest and fail on INTERNET, or on RECORD_AUDIO before M8. Logs must never contain book text, transcripts or notes.

## 7. Graphics

Development never waits for art. Every milestone starts with vector placeholders and generated covers. Later, in this order: app icon (M4), six retreat stills (M6), mode icons (M5), category icons and home hero. Prompts and formats are in docs 05 and 09. Each asset gets a manifest entry with source, licence and attribution, and contains no embedded text.

## 8. Licences

- Check each speech model's licence separately from its engine's.
- `piper1-gpl` is GPL. Do not bundle it unless the app may be GPL too. Android TTS avoids the issue.
- Check sherpa_onnx's bundled native components before release.
- The test corpus and any starter books must be public domain or self-made.

## 9. Git and privacy rules

The GitHub repository is **public**, so these apply from the first commit:

- Author and committer: `ItFlyingStart <5562995+ItFlyingStart@users.noreply.github.com>`, set for this repository only. The machine's global Git identity contains a private address and must not be used.
- No AI attribution in commit messages, trailers, pull requests, code comments or documentation.
- No real names, private email addresses, local user paths, device identifiers or personal books in files, screenshots, test data or logs.
- Signing keys and their passwords stay outside the repository; the certificate uses no personal name.
- Before every push: check the author and committer of all outgoing commits, and scan the diff for private details and secrets.
- One branch per milestone, small commits, tests green before merging to `main`.

## 10. Decisions needed

| Decision | Proposal | Needed by |
|---|---|---|
| Application ID (permanent once published) | `io.github.itflyingstart.readzen` | M0 |
| Physical test phone and Android version | Your daily phone | M4 |
| Distribution: Play Store or direct APK | Direct APK first | M4 |
| Repository licence | Undecided; without one, others have no reuse rights | First release |

## 11. First steps

1. Set the repository-only Git identity and commit the specification and this plan.
2. Create the project and safety settings from M0.
3. Build the test corpus and the layout prototype, then review the exit gate before starting M1.
