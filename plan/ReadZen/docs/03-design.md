# Visual design
## Direction
Quiet premium reading sanctuary: midnight navy, soft teal, warm parchment, generous spacing, restrained motion. Graphics should support reading rather than compete with it.

## Tokens
- Background #101B2B; surface #1B2B3F; elevated #263B51
- Accent #52D6BE; warm highlight #F5C77B; text #F3F4F1; muted #A9B9C9
- Light paper #F5F0E5; ink #233247
- Spacing 4/8/12/16/24/32; corners 12/20; touch targets at least 48 logical pixels
- Typography: system sans for UI; selectable serif/sans for reading; adjustable size and line height.

## Screens
1. Home: continue reading hero, daily goal ring, streak, recent books, bottom navigation.
2. Library: searchable cover grid, category filter, import action, progress bars; empty state with import CTA.
3. Reader: full-screen text, focus lens, tap/drag line selection, discreet chapter progress, controls hidden on tap. Bottom sheet for focus settings.
4. Goals: target editor (words or minutes), today progress, weekly view.
5. Insights: weekly words, active minutes, reading pace and book completion; label estimates.
6. Settings: language EN/NL, theme, accessibility, focus defaults, data management.
7. Import: file picker, metadata review, cover fallback, error and duplicate handling.

## Accessibility
Respect system text scaling, TalkBack labels and reduced motion. Provide non-drag focus controls, high contrast and no forced animation. Ensure highlighted text remains legible; allow focus lens off. Test large fonts, dark/light modes and landscape.

## Concepts
See design/*.svg for original static wireframes. These are illustrative layouts, not production screenshots.

## Alert Mode screens
- Mode selector: Zen / Alert / Training, with short explanations.
- Sprint setup: duration or word target, optional checkpoint interval, start.
- Reader: discreet mode badge, pause, lens controls, remaining sprint time.
- Checkpoint: main-idea recall, optional note, understood / unsure / skip.
- Alertness check: Alert / Okay / Sleepy / Very sleepy; dismissible.
- Break screen: pause reading, 2-minute break or end session; no pressure.
- Insights: optional alertness trends, sample size and privacy controls.

## Zen Break screens (v3)
Add a Zen destination to navigation. Show a retreat gallery with six illustrated scene cards, duration and optional sound controls. A full-screen retreat player has pause, exit, timer, mute and static mode. Eye-care reminders open a separate low-stimulation look-away screen with countdown and optional dimming. Keep native controls and all text accessible. See 08-zen-breaks.md and design/06–07 SVG concepts.
