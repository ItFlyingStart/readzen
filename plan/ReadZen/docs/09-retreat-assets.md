# Retreat graphics and sound production

## Local pipeline
Blender: compose 3D scenes, camera, lighting and slow water/foliage motion. ArtCraft: create consistent stylized icons and scene card art where supported. ComfyUI: generate original landscape concepts and refine stills; optionally animate with an available local workflow. Flutter: native text, controls and transitions. No local generation has been performed by this package.

## Scene prompt templates
Base: premium cinematic tranquil landscape, soft natural light, refined realistic painterly detail, restrained teal and warm amber palette, peaceful composition, no people, no text, no logo, no watermark, no harsh contrast, landscape 16:9. Produce a separate portrait 9:16 composition for phones; leave quiet space for controls.
- Japanese garden: moss-covered stones, stone lantern, maple leaves, small flowing stream, soft morning mist.
- Beach: quiet tropical shoreline, turquoise sea, gentle surf, palms, pastel sunrise.
- Lake: still alpine lake, reflected mountains, pine forest, wooden pier, early mist.
- Waterfall: secluded forest waterfall, mossy rocks, ferns, soft shafts of light.
- Forest: ancient trees, mossy path, ferns, dappled sunlight, subtle drifting mist.
- Observatory: quiet mountain observatory, starry sky, soft moonlight, distant peaks.
Negative: lettering, logo, watermark, people, distorted geometry, flicker, abrupt motion, oversaturation.

## Deliverables
Per scene: portrait still, landscape still, thumbnail, optional seamless 15–30 second loop, optional licensed ambient audio, attribution and source files. Start with stills and one audio loop; add video later. Avoid rapid motion, bright flashes and cuts. Check loop seam, phone crop, battery and readability. Use optimized WebP/JPEG stills and device-compatible compressed video/audio; measure actual package size and playback performance before shipping. Keep offline starter assets small; optional packs require explicit download and storage controls.

## Suggested manifest
scene_id, title_en, title_nl, portrait_path, landscape_path, thumbnail_path, loop_path, audio_path, attribution, license, source_path, version. Keep source .blend and ComfyUI workflow JSON; use only assets with appropriate rights. No embedded text in art.
