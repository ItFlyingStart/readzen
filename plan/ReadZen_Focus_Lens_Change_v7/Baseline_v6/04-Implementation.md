# Implementation roadmap and acceptance

## Phase 1 — Design foundation
Audit existing routes, state and persistence. Add theme tokens, typography, spacing, reusable retreat card, primary button, chips, navigation and accessibility semantics. Create screenshot tests for light/dark and large text. Preserve existing database and navigation.

## Phase 2 — Zen redesign
Build overview, retreat setup, immersive session and breathing screens. Integrate six still assets and local sound; reminder in settings. Add timer, pause, end, mute and reduced motion. Verify no sound until user starts it, correct duration, safe back navigation and no clipped controls.

## Phase 3 — Reader and app consistency
Apply new visual language to Home, Library, reader, progress and settings. Preserve import, reading position, focus lens, daily goals, Alert Mode, comprehension, eye-care reminders, virtual retreats and offline narration. Test English and Dutch, text scaling, rotation and small screens.

## Phase 4 — Local speech practice
Implement microphone permission, record/play/delete, local reference TTS, model management, transcription and text alignment. Add pause and speed estimates with clear labels. Validate on target Android devices; compare transcript with expected text and test noisy audio. Never label word match as pronunciation accuracy.

## Phase 5 — Advanced assessment (optional)
Evaluate language-specific acoustic models on English and Dutch recordings with human ratings. Only expose validated feedback; show confidence and limitations. Keep feature disabled if models are unavailable or unreliable.

## Release checklist
- Airplane-mode test after local assets/models are installed; no network calls.
- Reader position, goals and settings survive restart and migration.
- All six retreat cards open correct scene; audio mute, timer, pause and exit work.
- Screen reader labels, 48 dp targets, contrast and large text verified.
- Reduced motion and low-memory still fallback work.
- Microphone permission denial and interruption handled; recordings can be deleted.
- Profile cold start, memory, battery and frame pacing on target device; set budgets from measured results.
- Test local TTS voices in English and Dutch, including missing offline voice.
- Review asset/model licenses and privacy settings before distribution.

## Suggested project structure
```
lib/
  app/                 # router, theme, localization
  features/
    home/ library/ reader/ zen/ progress/ speech/ settings/
  core/                # local storage, audio, model runtime, errors
assets/
  retreats/            # manifest, images, audio, optional loops
  fonts/ l10n/
```

## Scope and confidence
High confidence in the UI redesign and offline architecture. Medium confidence in advanced phoneme assessment until model/device/language validation. This package specifies a design, not an implemented application. No existing source code was supplied for integration.
