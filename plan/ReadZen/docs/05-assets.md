# Graphics production
## Local tools
Use Blender for polished 3D book objects, environment renders and icon prototypes; ArtCraft tools for asset creation and editing where supported; ComfyUI for concept art, textures and cover-style backgrounds. Keep core UI native Flutter and vector-based, not flattened into images. No local tools have been run to create these concepts.

## Asset inventory
- App icon: open book with a subtle luminous teal focus line, adaptive Android foreground/background.
- Home hero: cozy abstract reading sanctuary, wide 16:9, with negative space for text.
- Category art: 8 square icons (fiction, business, technology, science, history, biography, philosophy, learning).
- Achievement icons: first chapter, 7-day streak, 100k words, book completed.
- Cover fallback: 2:3 portrait templates with title/author rendered in Flutter.
- Empty library illustration: stacked books and reading lamp, transparent background.

## ComfyUI prompt examples
Hero: cinematic premium 3D illustration of a quiet modern reading sanctuary, open book on a dark walnut desk, soft teal ambient light, warm amber lamp, midnight navy palette, calm elegant atmosphere, uncluttered composition, subject on right, negative space on left, no text, no logos, 16:9.
Category icon: single elegant 3D miniature [CATEGORY OBJECT], rounded sculptural form, teal and warm brass accents, soft studio lighting, isolated on solid midnight navy background, centered, no text, no logo, square.
Negative: lettering, watermark, logo, clutter, distorted objects, noisy background, oversaturated colors.

## Blender workflow
Model a simple beveled book and pages; use soft area lights, matte materials and orthographic camera for icons. Render transparent PNG for icons, 1024 square master; render hero at 1920x1080. Export optimized WebP/PNG variants for app assets. Review at actual phone size. Keep source .blend and ComfyUI workflow JSON alongside outputs. Check asset rights and book cover rights before distribution.

## Suggested folders
assets/brand, assets/hero, assets/categories, assets/achievements, assets/covers, assets/source. Use consistent filenames and an asset manifest. Do not embed text in generated art; localize text in Flutter.

## Alert Mode assets
Create three distinct, restrained mode icons: Zen (moon and book), Alert (sun and book), Training (target and book). Use Blender or ArtCraft for consistent 3D assets, ComfyUI for optional backgrounds. Keep reading text and all controls native. Prompt: isolated sculptural open book with small sun emblem, premium matte teal and warm brass, soft studio lighting, centered, clean silhouette, no lettering, square. Export transparent PNG at 1024 px and optimized sizes; verify legibility at 48 px. Use vector fallback for controls and accessibility.

## Retreat assets
See 09-retreat-assets.md for scene prompts, production and delivery requirements. Generate artwork with local tools where available; do not assume they have been run.
