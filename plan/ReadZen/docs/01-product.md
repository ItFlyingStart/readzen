# Product design
## Vision
Make reading enjoyable and consistent through an attractive library, guided visual focus and achievable daily goals. Train comprehension and attention, not just speed. No claims of guaranteed cognitive improvement.

## Users and use cases
- Import personal ebooks and resume reading immediately.
- Move a focus lens up/down to track a line without losing place.
- Set a daily word target, see remaining words and maintain a gentle streak.
- Read fiction, business, technology and other genres with separate settings.
- Review progress and optional comprehension checks.

## Core experience
1. Import an unencrypted EPUB or TXT via Android document picker.
2. Edit title, author, cover and category if needed.
3. Open book, select normal or focus mode.
4. Drag lens or use up/down controls; optionally enable auto-advance.
5. Save location automatically; show daily progress after session.

## Focus Lens
Selected visual line has stronger contrast and optional subtle enlargement; nearby lines retain context with progressively reduced emphasis. User can adjust focus radius (0–3 lines), tint, dimming, size, speed and motion. Provide a visible focus marker, not color alone. Touch drag, tap a line and accessible step buttons. Manual mode is default; auto mode starts only on request, pauses on interaction and stops at chapter end. Reflow recalculates lines without losing the underlying text position.

## Goals and measurement
Daily word goal default 1,000 (editable); optional time goal. Count unique text ranges traversed during active reading, not scrolling past content or repeatedly revisiting it. Display as estimated words read, not proof of comprehension. Store per-day totals in local time; define midnight split and timezone changes. Session timer pauses in background and after inactivity. Streak = days meeting the chosen goal, with rest days optional later.

## Training
Start with a comfortable pace. Optional timed passages, self-check questions and adjustable auto-advance. WPM = estimated words / active minutes; exclude very short sessions from trends. Do not equate higher speed with better understanding. No mandatory rewards or punitive streak resets.

## Scope
MVP: EPUB/TXT, library, reading, lens, bookmarks, daily goals, statistics, EN/NL, offline. Later: PDF with selectable text, notes, comprehension quizzes, optional ambient sound, achievements, backup/export. Scanned PDFs require OCR and are out of MVP. DRM-protected books are not supported; do not bypass DRM.

## Alert Mode extension
See 07-alert-mode.md. Add voluntary short sprints, optional recall checkpoints, self-reported alertness and rest suggestions. Alert Mode is an engagement aid, not a treatment for sleepiness. Keep Zen and Training modes available. Reward consistency and comprehension, never speed alone.

## Zen Break extension
Add optional eye-care reminders, movement breaks and a virtual retreat gallery. Separate screen-free eye rest from screen-based scenery. See 08-zen-breaks.md for flow and acceptance criteria. Breaks do not count toward reading goals.
