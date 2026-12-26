# ReadZen v7 — Focus Lens change package

Upgrade the existing Flutter Android app, not a rewrite. This package specifies the approved Focus Lens redesign and includes the v6 baseline unchanged. No application source was supplied; integration is a handoff, not a tested patch.

## Read in order
1. [Change scope](01-Scope.md)
2. [UX and visual design](02-UX.md)
3. [Technical design](03-Architecture.md)
4. [Implementation and tests](04-Delivery.md)
5. [Implementation agent instructions](05-Agent.md)
6. [Editable screen mockups](mockups/)
7. [Baseline v6](Baseline_v6/README.md)

## Key decisions
- Default to a three-line reading window; line and ruler modes remain optional.
- Keep reading controls hidden until tapped; no permanent large bottom panel.
- Manual focus works offline without AI. Auto pacing is opt-in.
- Narration and speech follow only when timing/alignment is available; no fabricated pronunciation scores.
- Preserve all v6 features and data; no cloud dependency.

This is a specification and editable visual handoff, not a compiled app. Mockups are illustrative, not production screenshots.
