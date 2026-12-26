# ReadZen v5 — Offline reading and pronunciation trainer

## Scope
Reconstructed consolidated design based on the available conversation summary; earlier package files were not available to merge. This is a specification, not a finished application. Preserve existing implementation when integrating.

## Product
Android Flutter, English and Dutch UI, offline-first. Beautiful distraction-free reader with adjustable font, theme, line spacing, movable line-focus lens, bookmarks, notes, daily word goals, reading history, timed sprints, alertness check-ins, comprehension questions, Zen breaks and virtual retreats. Optional offline narration with word/sentence highlighting. New optional Speak Mode.

## Speak Mode
Select paragraph → hear reference → record aloud → analyze locally → review feedback → retry. Pause/resume, cancel, replay and delete. Never require microphone for normal reading. No cloud API, analytics or remote inference. Explicit microphone permission and consent before recording.

## Local architecture
Flutter presentation → application services → local repositories (SQLite + app-private files). Native Android bridge via Kotlin/FFI for inference. Interfaces: SpeechRecognizer.transcribe(audio, language), PronunciationAnalyzer.assess(audio, reference, language), LocalTts.synthesize(text, voice), RecordingRepository.delete(id). Keep engines replaceable and independent of UI.

## Candidate engines (validate on target device)
- whisper.cpp multilingual tiny/base for offline ASR; transcript is not a pronunciation score. https://github.com/ggml-org/whisper.cpp
- sherpa-onnx for on-device speech recognition, VAD and TTS where supported; verify individual model languages and Android support. https://github.com/k2-fsa/sherpa-onnx
- Android TextToSpeech with verified offline voice; reject network-required voices. https://developer.android.com/reference/android/speech/tts/TextToSpeech
- Piper local TTS alternative; verify voice model license and Android integration. https://github.com/OHF-Voice/piper1-gpl
- Forced alignment and phoneme-level assessment require a separate validated acoustic model and pronunciation lexicon. Research Montreal Forced Aligner as a desktop evaluation tool, not a ready-made Android SDK. https://montreal-forced-aligner.readthedocs.io/

## Assessment
V1: transcript vs reference word alignment (omissions, substitutions, repetitions), pace, pauses, duration and completion. Label as reading accuracy and fluency estimates, not definitive pronunciation. ASR errors can reflect accent, noise or model bias. No phoneme score without validated phoneme-level evidence. V2: evaluate local acoustic alignment model, language-specific lexicon and calibrated scoring; offer phoneme feedback only after validation. Reference TTS is an example, not the only correct accent. Support en and nl separately; unsupported language/model combinations show clear limitations.

## Screens
Reader: top book/title and mode; central typography with movable focus lens; bottom progress and narration controls. Speak: reference paragraph, play reference, record/stop, waveform, replay, analyze. Results: highlighted word differences with accessible labels, pace, pauses, retry, save/delete. Progress: daily goal, reading minutes, practice sessions, trends. Settings: language, voice, model storage, privacy, accessibility, data export and delete.

## Data
Book(id,title,language,localPath,progress); session(id,bookId,mode,start,end,words); recording(id,sessionId,path,duration,createdAt); assessment(id,recordingId,engineVersion,language,wordMatches,pace,pauses,confidence,limitations); preferences. Recordings private by default, configurable retention, delete individual/all, exclude from automatic backups unless user opts in. Store audio in app-private storage; no uploads. Avoid logging transcripts or audio. Export only on explicit action.

## Offline model management
Install model packs via user-initiated download or local import; verify checksums, license, language, version and available disk. Show size before install, allow removal. Offline mode must not silently fall back to network. No fixed model size or latency promised; benchmark actual device. Model assets may require initial download unless bundled or sideloaded.

## Delivery phases
1. Existing reader and offline data; preserve current features.
2. Offline TTS and sentence highlighting; word timing only when supported.
3. Recording, replay, consent, deletion.
4. Local ASR, word alignment and fluency estimates; feedback with uncertainty.
5. Research and validate phoneme assessment on English and Dutch; release only if reliable.
6. Visual polish, accessibility, performance and offline QA.

## Suggested repository
lib/core/{database,storage,privacy,localization}; lib/features/{reader,focus,goals,alert,comprehension,zen,narration,speak,progress,settings}; lib/engines/{asr,tts,assessment}; android/ native bridges; assets/{themes,illustrations,models-manifest}; test/ and integration_test/. Use ARB localization, Flutter accessibility semantics and text scaling.

## Graphics
Create original calming backgrounds and illustrations with local Blender, ArtCraft and ComfyUI; export optimized WebP assets and keep UI text native. Use restrained teal, warm ivory, slate, clear focus indicators and accessible contrast. Avoid distracting motion in reading mode.

## Acceptance criteria
- Reader, goals, narration and supported speak analysis work in airplane mode after model installation.
- No network calls during offline operation; no cloud fallback.
- Microphone only active during visible recording; cancel and delete work.
- English/Dutch UI and language-specific model support tested.
- Word feedback is traceable to reference/transcript; uncertain results marked.
- Test noise, accents, short clips, interruptions, low storage and device thermal load.
- Benchmark latency, memory, battery and model size on actual Android device before choosing default.
- Screen reader, large text, reduced motion and color-independent feedback.

## Confidence
High in modular offline architecture and feasibility of local ASR and TTS. Medium for quality and speed on a specific phone. Phoneme-level scoring quality is unproven until model and language validation. This is a design proposal, not measured performance.
