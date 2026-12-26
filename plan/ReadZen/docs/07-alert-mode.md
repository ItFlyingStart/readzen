# Alert Mode and active reading

## Purpose
Help readers stay engaged when they feel sleepy. This is a voluntary reading aid, not a medical intervention or a guarantee of alertness. Genuine tiredness calls for rest.

## Modes
- Zen: quiet manual reading, optional lens, no prompts by default.
- Alert: manual lens, short sprints, optional checkpoints and break reminders.
- Training: configurable pace and comprehension checks; accuracy before speed.
All modes can be switched mid-session without losing position. Default to Zen; remember preferences per book.

## Alert session flow
1. Choose 3, 5, 10, 15, 20 or 30 minutes (default 5), or a word target.
2. Start reading; lens follows manual taps, drag or accessible step controls. Auto-advance is opt-in and pauses on touch, background or interruption.
3. At a configurable interval (e.g. 500 words), offer a checkpoint: recall the main idea, skip, or pause. Do not interrupt mid-sentence; avoid repeated prompts.
4. Optional self-report: alert / okay / sleepy / very sleepy. Never infer alertness from touch or camera.
5. On sleepy: offer a 2-minute movement break, shorter sprint or stop. On very sleepy: recommend rest; do not pressure continuation.
6. End with active time, estimated words, optional recall and alertness rating. No penalties for stopping.

## Checkpoints
MVP: user recalls the main idea, optionally writes a note or marks understood / unsure. No automatic correctness claims. Later: authored questions or optional AI-generated questions with explicit consent and source context; never upload books by default. Allow skip and disable. Track only actual answers, not skipped questions.

## Display
Offer brighter or warmer themes and adjustable contrast, not forced brightness. No flashing or mandatory pulses. Optional gentle haptics, off by default. Respect system reduced motion and accessibility settings. Keep the text readable at all lens radii.

## Data and insights
Store optional self-reported alertness (1–4), local timestamp, book, mode, session duration, break events and optional recall status locally. No camera, microphone, health inference or telemetry. Show patterns by time and book type only after enough observations (e.g. 5 sessions); label as associations, not causes. Allow delete and disable tracking. No medical diagnosis.

## Acceptance criteria
- Switching modes preserves the reading position and goal accounting.
- Sprint timer pauses in background and on explicit pause; resumes only when user chooses.
- Checkpoints occur at sentence boundaries and can be skipped or disabled.
- Alertness reports are optional, local, editable and deletable.
- A sleepy response offers rest, never automatically accelerates the reader.
- Lens controls work with TalkBack, large text and reduced motion.
- Unique-word accounting does not count skipped text or double count rereading.
