# Technical design

## Integration
Keep existing state management, renderer, navigation and storage. Add a focus_lens feature with domain models, controller, renderer adapter and UI. Separate logical text position from screen coordinates. Prefer renderer-provided text layout metrics; if unavailable, implement a renderer-specific adapter before enabling precise line tracking. Never assume fixed line heights.

## Model sketch
- FocusMode: off, line, window, ruler.
- AdvanceSource: manual, timed, narration, speechAlignment.
- FocusPreferences: bookId, mode, windowLines, dimStrength, paceWpm, autoAdvance, pauseOnTouch, themeOverride, schemaVersion.
- TextAnchor: bookId, chapterId, stable text locator (existing engine CFI or equivalent), optional character offset.
- FocusState: anchor, visibleLineRange, viewportFraction, source, status (idle/running/paused).

## Interfaces (pseudocode)
```
ReaderLayoutAdapter: locate(anchor), visualLines(viewport), anchorAt(point), scrollTo(anchor)
FocusController: enable(mode), moveTo(anchor), startTimed(), pause(), resume(), stop()
FocusPreferencesStore: load(bookId), save(bookId, preferences), reset(bookId)
NarrationTimingAdapter: stream of text ranges with timestamps and granularity
SpeechAlignmentAdapter: stream of aligned ranges with confidence and availability
```
These are proposed contracts, not existing APIs. Adapt to the actual reader engine.

## Rendering
Overlay behind text or use native text-range styling; avoid opaque overlays intercepting gestures. Compute visible line bounds after layout, account for wrapping, RTL, font scale, pagination, rotation and insets. Paint only the visible area. Recompute on layout changes, not every animation tick. Animate between positions gently; snap with reduced motion. Clip to reading viewport. Keep selection, links, annotations and accessibility semantics functional.

## State and timing
Use a monotonic clock for timed pacing; derive dwell from word count and WPM, with punctuation pauses configurable. Cancel timers on pause, exit, background or source switch. Manual input pauses timed mode; resume explicitly. Narration owns the anchor while active; do not run timed and narration controllers concurrently. Speech alignment is optional and must handle uncertain results. Never block UI on inference.

## Persistence and migration
Add versioned per-book preferences with defaults; use existing database migrations transactionally. Preserve original position and bookmarks. Store stable anchors, not pixel coordinates or visual line numbers. Save debounced preferences and reading position; recover gracefully from missing anchors. Rollback must leave old data readable where possible.

## Offline and privacy
No network, cloud inference or analytics required. Existing local speech pipeline remains optional; recordings app-private with explicit retention and delete. Never use recognition confidence as pronunciation quality. Handle missing models, TTS voices and permissions without disabling reading.

## References
Flutter accessibility: https://docs.flutter.dev/ui/accessibility
Flutter text layout: https://api.flutter.dev/flutter/painting/TextPainter-class.html
Android TTS: https://developer.android.com/reference/android/speech/tts/TextToSpeech
