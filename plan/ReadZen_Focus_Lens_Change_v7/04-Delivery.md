# Delivery plan and acceptance

## 1. Audit and baseline
Identify renderer, layout metrics, state management, routes, database and tests. Capture existing screenshots and regression tests. Confirm current supported formats and localization. Do not change data until migration plan is reviewed.

## 2. Visual foundation
Implement theme tokens, minimal chrome, focus painter and settings sheet. Start with manual Window mode. Add Line and Ruler. Test text selection, links and bookmark interactions.

## 3. Pacing and persistence
Implement opt-in timed advance, pause-on-touch, explicit resume, end-of-chapter behavior and per-book settings. Add local persistence and migration tests. Stop timers on lifecycle transitions.

## 4. Local integrations
Connect TTS range callbacks with sentence fallback. Connect optional speech alignment only when reliable; keep manual mode otherwise. Preserve visible recording status and stop action. No new cloud calls.

## 5. Polish and release
Test English/Dutch, light/dark, large fonts, small screens, rotation, TalkBack and reduced motion. Profile frame pacing and battery on a real Android device; set performance budgets from baseline measurements. Test airplane mode and regression of all v6 features.

## Acceptance checklist
- [ ] Window defaults to 3 visual lines; 1–7 lines configurable; Line and Ruler work.
- [ ] No clipped text, handle or controls; dimmed text remains readable.
- [ ] Reader chrome hides on tap; active playback/recording can always be stopped.
- [ ] Drag/tap moves focus; scrolling, selection, links and bookmarks still work.
- [ ] Timed mode pauses on touch, background and exit; no duplicate timers.
- [ ] TTS timing fallback works; speech tracking never invents alignment.
- [ ] Per-book preferences and position survive restart, reflow and migration.
- [ ] Offline mode works with missing voice/model and denied microphone permission.
- [ ] Accessibility, reduced motion and localization verified on Android.
- [ ] Existing reading, Zen, goals, comprehension, narration and speech features regressions pass.
