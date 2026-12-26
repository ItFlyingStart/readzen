# Architecture
## Simple offline-first structure
Flutter UI -> application controllers (Riverpod) -> domain services -> repositories -> Drift SQLite + app-private files. No backend needed for MVP. Separate rendering adapters from reading logic.

## Modules
- library: import, metadata, cover, search, categories, delete.
- reader: chapter navigation, typography, theme, stable reading position.
- focus: visual line geometry, selection, lens rendering, auto-advance.
- goals: daily targets, session accounting, streaks.
- statistics: daily aggregates, WPM trends, optional comprehension.
- settings: language, accessibility, theme, export later.

## Focus engine
Use Flutter text layout (TextPainter / RenderParagraph geometry) for reflowable text. Map each laid-out visual line to stable chapter text offsets; use selection boxes for highlights. Lens overlay should not change layout when moving; if enlargement is enabled, use a separate magnified overlay or reflow deterministically to avoid jumping. Preserve inline styles, links and bidirectional text; prototype EPUB layout before choosing renderer. Scroll when focus approaches viewport edge. Clamp at chapter boundaries. Recompute geometry on font, width or orientation changes. PDF later requires page text boxes and coordinate transforms; fallback to normal reading for scanned pages.

## Data model
- Book(id, title, author, format, localPath, coverPath, categoryId, importedAt)
- Chapter(id, bookId, ordinal, text or resourcePath)
- ReadingPosition(bookId, chapterId, textOffset, updatedAt)
- Bookmark(id, bookId, chapterId, textOffset, label, createdAt)
- ReadingSession(id, bookId, startedAt, endedAt, activeSeconds, estimatedWords)
- ReadRange(sessionId, chapterId, startOffset, endOffset) for deduplication
- DailyGoal(id, metric, target, effectiveFrom)
- DailyProgress(localDate, estimatedWords, activeSeconds)
- ReaderSettings(bookId nullable, fontSize, lineHeight, theme, focusRadius, dimming, speed)
- Category(id, name)
Use foreign keys, transactions and schema migrations. Store imported files in app-private storage; deletion removes associated data after confirmation. Escape/sanitize imported HTML and do not execute scripts or load remote resources.

## APIs (domain contracts)
BookRepository.importBook(file); ReaderRepository.savePosition(position); FocusEngine.selectLine(index); FocusEngine.move(delta); GoalService.recordRange(range); GoalService.summary(date). Use pure functions for counting and deduplication. Test offsets across Unicode, reflow, chapter boundaries and duplicate ranges.

## Privacy and reliability
No telemetry by default. Keep books local; Android file picker grants explicit access. Copy selected content into private storage, handle failed imports atomically, limit archive extraction size and reject unsafe paths. Handle low storage and interrupted sessions. Never imply DRM support. Back up user data only with explicit consent.

## Technology candidates
Flutter/Dart, Riverpod, Drift, go_router, intl/flutter_localizations, file_picker, fl_chart. Evaluate EPUB rendering packages against text geometry, accessibility and maintenance; do a spike before committing. https://api.flutter.dev/flutter/painting/TextPainter-class.html ; https://pub.dev/packages/epub_view ; https://pub.dev/packages/go_router

## Alert Mode extension
Add SessionMode (zen/alert/training), SprintController (idle/running/paused/completed), CheckpointService and AlertnessRepository. Keep timer based on monotonic elapsed time while foreground and active; persist recoverable session state. Store AlertnessCheck(id, sessionId, timestamp, rating), BreakEvent(id, sessionId, startedAt, endedAt), Checkpoint(id, sessionId, textOffset, status, note nullable). Make ratings optional; cascade deletion and provide local data controls. Aggregate only opt-in data. No automatic sleep detection. Checkpoint scheduling uses sentence boundaries and configurable intervals. Test lifecycle transitions and duplicate events.

## Zen Break extension
Add break domain service, reminder scheduler based on foreground active reading time, retreat catalog, media playback adapter and local break repository. Use 08-zen-breaks.md data model. Pause reader and sprint before opening break; restore saved position on exit. Keep playback lifecycle separate from reading accounting. Bundle a small starter set; use static fallback when optional media is absent. Test audio focus, lifecycle, timers and interruption recovery.
