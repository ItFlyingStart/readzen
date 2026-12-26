# Asset production brief

## Visual direction
Generate original cinematic nature scenes with realistic lighting, calm compositions, atmospheric depth and restrained color. No people, lettering, logos, UI or watermarks. Keep bottom quarter relatively quiet for text overlay; avoid a busy focal point under controls. Create separate landscape card crops and portrait scene masters rather than stretching one image. Review all outputs manually.

## Six retreats
| ID | Scene prompt | Sound | Optional motion |
|---|---|---|---|
| zen_garden | Misty Japanese garden, still koi-free pond, stone lantern, maple foliage, soft dawn | gentle stream and birds | water ripples, drifting petals |
| tropical_beach | Quiet tropical cove, turquoise sea, warm sunset, palm silhouette | ocean surf | slow waves |
| mountain_lake | Alpine lake, wooden jetty, layered mountains, soft dawn mist, reflection | lake and wind | mist and ripples |
| waterfall | Secluded waterfall, mossy rock, emerald pool, diffused light | flowing water | waterfall and spray |
| enchanted_forest | Ancient forest path, soft sunbeams, moss and ferns | leaves and birds | leaves and light |
| observatory | Small observatory under a clear starry night, mountains, deep indigo sky | quiet night wind | subtle stars |

## Deliverables per scene
- 1080 x 1920 portrait master; 1200 x 900 card crop; 1600 x 900 hero crop where composition permits.
- Optimized WebP stills; optional short seamless video loop (no flashing, no abrupt cuts), with still fallback.
- Licensed local ambient audio loop, seamless and normalized; separate from video so mute works.
- Manifest: id, localized title/description, image paths, optional loop, audio, license, attribution, duration.

## Workflow
Use local ComfyUI for stills; Blender for optional controlled scene motion; ArtCraft for asset preparation. Generate a consistent contact sheet for review, then individual full-resolution assets. Check cropping, artifacts, seam, brightness, text contrast and audio loudness on Android. No dependency on these tools at runtime. Start with stills; add motion only after performance testing.

## Mockups
The included SVGs are editable wireframe layout studies with illustrative scenery, not final cinematic assets. Replace scenery with approved production artwork before release.
