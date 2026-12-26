# Visual design and screen specifications

## Direction
Quiet editorial wellness: cinematic nature photography, dark ink surfaces, warm ivory text and restrained jade accents. Avoid cartoon geometry, repeated heavy cards, oversized panels, bright neon and decorative gradients that obscure content. Maintain readability in sunlight and dark mode.

## Tokens
| Token | Dark | Light |
|---|---|---|
| background | #101A23 | #F6F4EF |
| surface | #192733 | #FFFFFF |
| raised | #223441 | #E9EDE9 |
| primary | #75D5BF | #176B5B |
| onPrimary | #10251F | #FFFFFF |
| text | #F3F4EF | #172823 |
| secondary | #B5C4C8 | #465D57 |
| outline | #3C505B | #CBD4CF |
| accent | #E4C28A | #795722 |

Use bundled, properly licensed typography (e.g. Manrope for UI, a readable serif for book text); system fallback for missing glyphs. UI titles 28/34, section 20/26, body 16/24, labels 14/20 sp. Reader font size adjustable. 4/8/16/24/32 dp spacing; 16–20 dp card radius; minimum 48 dp touch targets. Contrast-check text on images with a gradient scrim; do not rely on color alone. Support text scaling, TalkBack, reduced motion and system theme.

## Zen Breaks overview
Top: compact title and settings action; subtitle 'A quiet moment for your mind.'
Hero: one featured retreat, wide 16:9 image, bottom-left title and short descriptor, play/enter affordance. Featured item opens the retreat setup; do not auto-play sound.
Next: compact guided breathing row with icon, description and chevron. Open dedicated breathing screen.
Explore retreats: two-column grid of image-first cards, 4:3 crop, title below image and optional short sound label. Six retreats: Japanese Zen Garden, Tropical Beach, Mountain Lake, Waterfall Sanctuary, Enchanted Forest, Celestial Observatory. Feature one of six, not an extra duplicated card; show remaining five in grid. Use a single column on narrow screens or large text.
Eye-care reminder: compact settings row below retreats or in settings; keep reminder discoverable, default off. Explain active reading time. Never imply screen viewing rests eyes: look away instead.
Navigation: Home, Library, Zen, Progress; selected state uses jade icon and label, subtle background. Preserve navigation state.

## Retreat setup
Full-bleed 9:16 scene, immersive but with system insets. Top back button and optional mute toggle. Bottom sheet uses dark scrim and compact rounded surface, title, one-line description, duration chips (1, 3, 5, 10 min), sound toggle and Begin retreat button. On small screens allow sheet scrolling; never cover back control. No forced animation or audio. On start collapse setup panel; show subtle timer and pause/end controls on tap. End returns to overview; session completion is gentle, no forced score. Respect system reduced motion; provide still image fallback.

## Breathing
Dedicated uncluttered screen: title, gentle animated circle with text cues, start/pause/end, duration and optional sound. Comfortable breathing, no forced breath holds; stop anytime. Reduced motion uses text and static visual. No medical claims.

## Reader
Focus on book content. Compact top bar with back, title, settings; bottom toolbar appears on tap: focus lens, narration, Speak Mode, bookmark. Movable focus lens dims outside selected lines without hiding text. Adjustable font, line spacing, theme and margins. Daily goal and session progress are accessible but not intrusive. Preserve reading position.

## Home / Library / Progress
Home: resume reading hero with cover and progress, daily goal, quick Zen and Speak actions. Library: search, import, sort, book cover grid, reading status; accessible list alternative. Progress: weekly reading minutes, pages/words, goal streak, comprehension and optional speech practice trends; distinguish estimates from measured data. Empty states include a clear next action.

## Speak Mode
Choose paragraph, listen to offline reference, record, stop, playback, analyze locally. Show transcript alignment, omitted/repeated words, pace and pauses; mark uncertain recognition as uncertain. Keep pronunciation assessment separate from transcription. Offer retry and delete recording. Do not claim phoneme accuracy without validated models. Optional feature, not a barrier to reading.
