# v4 implementation addendum

1. Retain all v3 requirements and complete the core reader and Focus Lens first.
2. Prototype Android TTS initialization, offline voice discovery and sentence progress on a physical device. Follow Android package visibility requirements for TTS services. Verify installed plugin API and current platform documentation before coding.
3. Add a NarrationService adapter and controller, persisted per-language preferences, sentence segmentation and offset mapping. Add reader transport controls and accessible labels.
4. Add read-along highlighting, seek, sentence repeat and chapter transitions. Keep focus geometry independent from TTS. Use sentence fallback if progress is unavailable.
5. Integrate Zen Breaks and Alert Mode: pause speech on break, preserve position, no surprise auto-resume; listening time separate from active reading and daily word goals.
6. Add unit tests with fake engine, widget tests for controls and localization, and physical-device tests for offline voices, audio focus, interruption and long books. Run flutter analyze and flutter test; document actual results and device limitations.
7. Optional later: background playback with media session and notification, lock-screen controls, sleep timer. Do not claim screen-off support until implemented and tested.

## Data additions
NarrationPreferences(languageTag, engineId, voiceId, rate, pitch, volume, followFocus); ListeningSession(bookId, startedAt, endedAt, seconds). Store locally; validate voice availability on each device. Reuse ReadingPosition with sentence-boundary resume. Add schema migration and deletion tests.

## UI additions
Reader: compact expandable player with play/pause, stop, previous/next sentence, speed and voice settings. Show offline status and fallback message. English/Dutch localization. See design/08-narration.svg. No new graphics required for core controls.
