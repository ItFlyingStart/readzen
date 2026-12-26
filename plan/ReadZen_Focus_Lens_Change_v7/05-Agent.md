# Instructions for implementation agent

Work in the existing ReadZen Flutter repository. Read this package and Baseline_v6 first. Inspect code and tests before proposing changes; do not assume file paths, packages or APIs. Implement incrementally using the current architecture.

1. Report current renderer, state, storage and supported formats; identify blockers to visual-line measurement.
2. Implement manual focus lens and compact reader chrome behind a feature flag. Add theme-aware Window (3 lines default), Line and Ruler modes.
3. Implement settings sheet and per-book persistence with migration and regression tests.
4. Add opt-in timed advance with lifecycle cancellation and explicit resume. Integrate local narration timing and optional speech alignment with graceful fallback.
5. Add English/Dutch strings, semantics, reduced motion and tests from 04-Delivery.md.
6. Run available format/analyze/test commands; report actual results, limitations and changed files. Do not claim tests passed if not run.

Constraints: no cloud APIs, no forced microphone permission, no new model dependency for basic focus, no destructive data migration, no fabricated pronunciation scores. Keep current reader and other features working. Do not overwrite user data. Ask before adding major dependencies or changing storage format incompatibly.
