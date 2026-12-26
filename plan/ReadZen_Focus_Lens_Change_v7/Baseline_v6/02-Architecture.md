# Architecture

## Boundaries
Flutter presentation -> application use cases -> domain interfaces -> local adapters. Keep existing reader engine and database where practical; do not rewrite working features merely for visual redesign. Suggested modules: reader, library, zen, narration, speech, progress, settings, assets. State management: retain existing approach; Riverpod is an option if none exists.

## Local storage
SQLite via an existing compatible Flutter database layer (e.g. Drift); store books, reading positions, sessions, goals, bookmarks, preferences, retreat sessions, speech attempts and analysis version. Audio files in app-private storage, not database blobs. Store relative paths, retention setting and delete controls. Exclude sensitive recordings from backups by default where platform supports it; document Android backup behavior. Use migrations and transactional writes. No telemetry or remote inference.

## Interfaces
- NarrationService: listVoices(language), speak(text), pause(), stop(), progress events. Android TTS voices must be installed locally; verify voice network requirement and handle missing voice. Word boundary callbacks vary by engine; fallback to sentence highlighting.
- RecordingService: permission, start, stop, playback, delete. Request microphone only when recording is initiated; handle interruption and denied permission.
- TranscriptionService: loadModel, transcribe(audio, language), cancel, unload. Candidate whisper.cpp or sherpa-onnx via native bridge/FFI; benchmark device performance, memory and model licensing. Models may be installed by user from local files; no runtime network requirement.
- AlignmentService: compare expected text with transcript; normalize punctuation, align tokens and flag omissions/repetitions. Report word match, not pronunciation score.
- FluencyService: estimate duration, pauses and words per minute; disclose that silence detection and transcription can be imperfect.
- PronunciationAssessment: optional separate validated acoustic model; language-specific phoneme alignment and confidence. Do not ship numerical pronunciation scores until validated against human ratings. If unavailable, show listening and playback coaching instead.
- RetreatService: load bundled manifest, still/loop, ambient audio, timer, pause, stop. Audio and video lifecycle tied to session and app background policy.

## Offline policy
Bundle core UI, images and basic audio; optional large models installed from local storage with checksum and version manifest. No cloud API, no analytics, no account. App works without microphone permission or speech models. Document storage size before model import. Process on background isolates/native worker; cancel on request, unload models when idle. Do not block UI. Handle low memory, missing models, device rotation and audio focus loss.

## Security and privacy
App-private files, explicit recording consent, visible recording indicator, delete one/all recordings, no automatic uploads. Minimize retained audio; allow opt-in retention. Do not log transcripts or audio paths in production. Review third-party model and asset licenses. Local processing does not automatically mean encrypted storage; evaluate device-backed encryption if needed.

## References
https://developer.android.com/reference/android/speech/tts/TextToSpeech
https://developer.android.com/guide/topics/media/mediarecorder
https://github.com/ggml-org/whisper.cpp
https://github.com/k2-fsa/sherpa-onnx
https://docs.flutter.dev/
