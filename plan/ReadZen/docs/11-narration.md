# v4: Offline read-aloud

## Scope
Add optional narration using Android TextToSpeech through flutter_tts. No generative AI, API keys, server, or cloud dependency. Voice quality and offline availability depend on the installed engine and voice; some engines use network voices. Select only installed voices verified as not requiring a network connection for offline mode. If unavailable, explain how to install an offline language voice in Android settings; never silently use network voices. Android TTS is not necessarily non-ML internally; no generative AI service is required by ReadZen.

## Experience
- Reader toolbar: listen/pause/resume/stop, previous/next sentence, speed, voice and language selection, volume. English and Dutch UI and voices where installed; language of book can differ from UI. Test voice preview with a short local sample.
- Read Along: synchronize Focus Lens to spoken sentence and, when supported, word ranges. Use progress callbacks where available; map chunk-relative offsets to canonical chapter offsets. Never promise exact word sync on every engine. Sentence-level fallback and manual focus remain available.
- Listen Only: screen can turn off only if background playback is explicitly implemented and tested; otherwise explain foreground-only limitation. Background playback is a later milestone requiring Android media session, foreground service, notification controls and platform policy review.
- Guided reading: narration drives lens and scrolling; manual seek restarts at sentence boundary. Pause on opening Zen Break, interruption or leaving reader in foreground-only mode. Resume only on user action. Keep eye-care breaks separate from narration; eyes-closed breaks use optional ambience only.
- Repeat sentence, chapter navigation, adjustable rate; optional pause at paragraph boundary. No automatic speed escalation. Sleep timer optional later.
- Respect audio focus, calls, headphones disconnect, media controls if supported, accessibility and system screen reader; avoid competing speech. Do not speak private book content outside device. Handle engine initialization failure, missing voice, unsupported language, long text and cancellation gracefully.

## Implementation
NarrationController states: idle, initializing, ready, speaking, paused, completed, error. NarrationService wraps flutter_tts; inject fake for tests. Segment chapter text into sentence-sized chunks within engine limits, retaining canonical UTF-16 offsets and mapping to reader offsets. Handle Unicode, punctuation, abbreviations, RTL, and language changes; do not assume progress offsets are identical across engines. Verify callback offset semantics on real devices. Cancel stale callbacks using a generation token after seek/stop. Save position at sentence boundary; on engines without true pause, resume by restarting current sentence. Avoid counting repeated spoken ranges twice; listening is tracked separately from active visual reading and excluded from word goals by default. Never claim listening equals reading.

## Acceptance criteria
- Airplane-mode test with installed offline English and Dutch voices; no network calls by app. Missing/offline-ineligible voice yields actionable message.
- Play, pause, resume, stop, sentence seek, chapter boundary, rate and voice changes work; no stale highlight after rapid seeks.
- Read-along follows callbacks or falls back to sentence highlighting; reflow and orientation preserve position. Unsupported callbacks do not crash.
- Breaks and app lifecycle pause narration and timers; interruptions do not auto-resume unexpectedly. Test audio focus and screen reader behavior on device.
- Local settings persist; deletion removes narration bookmarks/settings associated with book. No book text in logs.

## References
https://pub.dev/packages/flutter_tts
https://developer.android.com/reference/android/speech/tts/TextToSpeech
https://developer.android.com/reference/android/speech/tts/Voice
https://developer.android.com/media/optimize/audio-focus
