# Roadmap and acceptance
## 0. Prototype
Validate EPUB parsing and line geometry with a small sample corpus. Demonstrate selection after font resize, scrolling and rotation. Decide renderer based on results.

## 1. Library and reader
Import EPUB/TXT; cover fallback, search, category, resume, bookmarks. Acceptance: imported book opens offline; position survives restart; malformed files show an actionable error; deletion requires confirmation.

## 2. Focus Lens
Manual line selection, radius and dimming, drag and step controls; optional auto-advance. Acceptance: correct line stays selected after reflow; no layout jumps when moving; auto mode pauses on touch/background; TalkBack can operate controls.

## 3. Goals and insights
Daily word targets, active time, progress, history and gentle streaks. Acceptance: rereading same range does not inflate daily unique words; midnight and timezone tests pass; background time excluded; progress survives restart.

## 4. Polish
EN/NL translations, themes, accessibility, graphics, performance and device testing. Acceptance: no clipped UI at large text sizes; smooth scrolling on target Android device; no network needed for core functions.

## 5. Optional extensions
PDF text geometry, comprehension exercises, vocabulary, achievements, backup/export. PDF scans use normal view until OCR is separately designed.

## Test matrix
Unit: word segmentation, range merging, goals, streaks, focus movement. Widget: reader controls, library, goal editor, localization. Integration: import -> read -> restart -> resume; background/resume; storage failure; large book. Manual: TalkBack, font scaling, rotation, low contrast, dark/light, long titles, mixed scripts.

## Alert Mode milestone (after core reader and goals)
Implement modes, short sprints, optional recall checkpoints and self-reported alertness. Test pause/background/resume, mode switching, checkpoint boundaries, opt-out and deletion. Add insight trends only after sufficient observations. Validate on a real Android device; no claim of automatic sleep detection.

## 6. Zen Breaks
Implement opt-in eye-care reminders, break lifecycle and static retreat gallery first. Then add local ambient audio and optional looping scenes. Validate the acceptance criteria in 08-zen-breaks.md, including foreground-only timers, interrupted playback, reduced motion and exact reading resume. Test on a real Android device with headphones and audio interruptions.
