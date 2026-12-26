# Zen Breaks and virtual retreats

## Purpose
Offer optional eye-rest reminders and a peaceful virtual retreat between reading sessions. This is a wellness convenience, not a medical treatment or a substitute for sleep.

## Break types
- Eye rest: default reminder after 20 active reading minutes; invite the reader to look at a real distant object for at least 20 seconds (20-20-20 rule). Screen shows a simple countdown, then dims or goes dark. No need to stare at the phone.
- Blink and relax: 30 seconds, optional gentle reminder to blink naturally.
- Eyes closed: 1–5 minutes, optional audio-only guidance; screen dark and controls accessible.
- Movement: 2 minutes, optional stand/stretch suggestion; no prescribed exercises.
- Virtual retreat: 1, 3, 5 or 10 minutes, scenery with optional ambient sound.
- Breathing: optional slow visual or audio cue; comfortable natural breathing, no breath holds or forced pace.

## Retreat collection
1. Japanese Zen Garden: stone lanterns, bamboo, stream, birds.
2. Tropical Beach: gentle waves, breeze, distant birds.
3. Mountain Lake: still water, forest, soft wind.
4. Waterfall Sanctuary: falling water, forest ambience.
5. Enchanted Forest: leaves, birds, soft rain.
6. Celestial Observatory: night sky, quiet wind.

## Flow
Pause reading and save position -> choose break -> optional duration and sound -> start -> pause/stop or finish -> return to saved position. Eye rest and virtual scenery are separate options: looking at a screen does not replace looking away. A retreat can also be opened from the Zen tab without starting a reading session.

## Reminders
Opt-in, configurable interval (default 20 active minutes), dismiss, snooze or disable. No repeated nagging. Pause interval while backgrounded, reading paused, or on break. Reset after a completed eye break; do not mark a skipped break as completed. Offer a gentle movement/rest suggestion for self-reported sleepiness, never force a visual exercise.

## Experience
Full-screen scene, unobtrusive controls, sound volume and mute, timer, pause, exit and resume. No autoplay audio; respect system audio focus and reduced motion. Static still fallback and audio-only option. No flashing. Screen may dim for eyes-closed mode; do not override system brightness or keep screen awake unnecessarily. Allow screen lock and stop or pause audio according to user choice. No health claims.

## Data and privacy
Retreat(id, titleKey, sceneAsset, stillAsset, audioAsset nullable, durationOptions, attribution); BreakEvent(id, sessionId nullable, type, startedAt, endedAt nullable, status completed/skipped/interrupted, retreatId nullable); BreakSettings(enabled, intervalMinutes, soundEnabled, volume, reducedMotion). Store locally; break time excluded from reading time and word counts. Allow delete history and disable tracking. No camera, microphone, health inference or network required.

## Acceptance criteria
- Reminder fires after configured active reading time, not background time; can be dismissed or disabled.
- Starting a break pauses reading timer, lens and sprint; position survives restart.
- Returning restores the exact book position and mode; no break time credited as reading.
- Eye-rest screen explicitly asks users to look away; no video during eye rest.
- Retreats support mute, volume, pause, stop, timer, static fallback, reduced motion and TalkBack.
- Missing media falls back to a still or simple neutral screen; no crash or forced download.
- Audio respects interruptions; no automatic playback on app launch.
- All labels localized EN/NL; accessible controls and large text.

Reference: https://www.aao.org/eye-health/tips-prevention/eye-strain-from-computers (general screen eye-strain guidance).
