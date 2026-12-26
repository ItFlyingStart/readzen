# Codex addendum — v3
Read the existing Codex prompt and all docs, especially 08-zen-breaks.md and 09-retreat-assets.md. Preserve the v2 requirements.

Implement a Zen tab with a six-scene catalog and optional break reminders. Begin with static placeholder art, eye-rest countdown and local state; do not block on generated assets. Add retreat player with timer, pause, stop, optional audio, mute and volume. Keep eye rest separate from virtual scenery. Use native accessible controls, EN/NL strings and reduced-motion support. No forced breaks, audio autoplay or health claims.

Implement local BreakEvent and settings migrations; pause reading, sprint and focus auto-advance before a break. Exclude break time from reading goals. Restore position on return and recover safely after process death. Test active-time scheduling, snooze, disable, duplicate reminders, interruptions, background, missing assets, audio focus, timer completion, and resume. Run flutter analyze and flutter test and report actual results.

Production: use locally available Blender, ArtCraft and ComfyUI for optional graphics. Follow 09-retreat-assets.md; retain editable sources and attribution. Do not claim assets generated unless verified. Provide an asset manifest and setup instructions. Implement incrementally after core reader, focus and goals.
