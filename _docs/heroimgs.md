# Echo — image brief

Used only on Welcome, onboarding and starter-pack covers. Everywhere else the interface stays photo-free; user lessons get procedural covers drawn from their own pitch contour.

## Sources and licensing

- **Current set (D1):** 8 CC0 photos from StockSnap, found through the Openverse API (Unsplash and Pexels block scripted access). StockSnap's CDN serves 960 px versions only; the welcome hero should be replaced with a ≥ 2560 px original before release.

- Unsplash (Unsplash License) or Pexels (Pexels License): free to use, no attribution required, but Echo credits every photo anyway.
- Record each file in `apps/echo/assets/images/ATTRIBUTION.md`: file name, photographer, source URL, license, download date.
- No recognisable brands, logos or text in frame. No images that imply a real person endorses Echo.

## Treatment (applied by `tools/grade_images.py`)

1. Crop to target ratio, focal point kept off-centre (left third) so UI text fits on the right.
2. Desaturate, then gradient map: shadows `#0D0F14` → mids `#5A4FA8` (lavender) → highlights `#FFD9C4` (peach).
3. 2 % film grain, slight vignette.
4. Export WebP, quality 82; widths 1280 and 2560.

## Shot list

| Slot | Subject | Mood | Ratio |
|---|---|---|---|
| Welcome hero | Person speaking with headphones near a window, soft morning light, side profile | calm, focused | 16:9 |
| Onboarding · Goal | Small meeting at a table, one person mid-sentence, others listening (backs/blur) | warm, professional | 4:3 |
| Onboarding · Microphone | Close-up of a microphone or headset on a desk, shallow depth of field | quiet, crafted | 4:3 |
| Onboarding · Headphones | Over-ear headphones resting on a notebook | calm | 4:3 |
| Starter pack · Meetings | Video-call setup on a laptop, viewed from behind | professional | 3:2 |
| Starter pack · Interviews | Two chairs facing each other in a bright room | anticipation | 3:2 |
| Starter pack · Small talk | Coffee cups on a café table, two people out of focus | relaxed | 3:2 |
| Starter pack · Presentations | Person at a whiteboard, mid-gesture | confident | 3:2 |
| Empty Library | (no photo) Phosphor duotone illustration | — | — |
