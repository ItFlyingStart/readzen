# Codex implementation prompt
You are implementing ReadZen, an offline-first Flutter Android ebook reading trainer. Read all documents in this package first. Build the MVP incrementally, with tests and a clear README. Do not claim features are implemented until verified.

Requirements: import unencrypted EPUB and TXT using Android file picker; local library with cover, search and categories; resume reading; bookmarks; customizable typography and themes; movable Focus Lens with selected line emphasis and configurable surrounding-line fade; manual drag/tap and accessible up/down controls; optional user-started auto advance; daily unique-word goals and progress; English and Dutch localization. Store data locally with Drift. Use Riverpod and go_router. No backend or account.

First prototype text layout and stable offsets with EPUB content; verify line geometry after reflow and orientation changes. Do not assume a generic EPUB widget exposes line geometry. Keep focus rendering separate from import and goal logic. Do not execute scripts or fetch remote resources embedded in books. Reject DRM-protected files with a clear message. PDF support is a later milestone.

Use native Flutter UI for text and controls. Visual direction: premium midnight navy, teal, warm amber, quiet typography, rounded surfaces. Blender, ArtCraft tools and ComfyUI are available locally for optional graphics. Use the asset plan in 05-assets.md; generate assets only if tools are available, otherwise use original vector placeholders. Keep source assets and generation instructions.

Implement milestone by milestone. Add unit tests for range deduplication, goals, Unicode word counting and focus movement; widget tests for reader and localization; integration test import/resume. Run flutter analyze and flutter test, report actual results and remaining limitations. Ask before destructive operations. Deliver source, setup instructions, asset manifest and a short test report.

## Alert Mode extension
Read 07-alert-mode.md and implement after the core reader and goal accounting. Add Zen/Alert/Training modes, voluntary 3–30 minute sprints, optional sentence-boundary recall checkpoints, self-reported alertness and rest suggestions. No automatic sleep detection or medical claims. No forced prompts, camera, microphone, cloud upload or punitive streaks. Pause on background and interaction as specified; preserve position. Add tests for lifecycle, opt-out, deletion, checkpoint scheduling and mode switching. Include the new screens and assets in the implementation plan. Report actual test results.

## v3 extension: Zen Breaks
Read 08-zen-breaks.md, 09-retreat-assets.md and 10-v3-implementation.md. Add optional eye-care reminders, screen-free eye rest, virtual retreat gallery and local ambient playback. Preserve all earlier features. Pause reading and exclude break time from goals. Implement and test lifecycle, accessibility, localization and offline fallbacks. Start with static scenes; generate optional assets locally only when available.

## v4 extension: Offline narration
Read docs/11-narration.md and docs/12-v4-implementation.md. Add Android native TTS via flutter_tts, without generative AI or cloud dependency. Restrict offline mode to installed non-network voices, explain missing voices, and never silently fall back to network. Implement read-along with sentence fallback, transport controls, voice and speed settings, safe lifecycle handling and separate listening statistics. Test on a real Android device in airplane mode when available; clearly report unverified device behavior. Preserve all v3 features.
