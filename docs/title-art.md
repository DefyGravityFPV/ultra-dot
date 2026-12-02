# Ultra Dot screen artwork

The built-in ImageGen tool revised the original pointed fighter into the spherical ship in the [240×160 title bitmap](../SCRIPTS/UltraDot/title.bmp). The installer ships bands generated from that master. The game draws the title and controls itself.

## ImageGen edit prompt

> Edit this 3:2 Ultra Dot sci-fi title artwork. Preserve the same dark open upper and lower bands for game text, the outer alien crescent ships with orange/violet weapons, edge framing, starfield, and restrained planet rim. Make just one substantial change: completely replace the central white winged fighter with a powerful, unmistakably BALL-SHAPED human spacecraft. Its external silhouette is a clean complete circle, like a large white spherical pilot vessel, with no pointed nose, wings, fins or protruding panels. Sculpt ring seams and chunky white ceramic armor curved convincingly around the actual three-dimensional sphere, a thin recessed dark observation slit and one intensely bright cyan power core on its curved front. Show a short aqua propulsion stream behind the sphere to suggest tremendous momentum, separate from but aligned to the ball so it stays clearly round. The ball occupies about 42% of the entire image height and is the strongest, brightest readable silhouette at center. Keep the opposing red/violet crescent ships and projectiles clearly alien by contrast. No text or logos. Modern high-end illustrated key art, strong readability when reduced to a 240-by-160 source bitmap.

## Export

Export the 3:2 image as an opaque 240×160 24-bit BMP. The renderer paints one band at a time at 2×. After replacing a master, run the generator to produce the installable bands.

```powershell
ffmpeg -i title-source.png -vf "scale=240:160:flags=lanczos" -pix_fmt bgr24 -frames:v 1 SCRIPTS/UltraDot/title.bmp
pwsh -NoProfile -File tools/make-screen-bands.ps1
```

## Signal Lost

The built-in ImageGen tool created the [results bitmap](../SCRIPTS/UltraDot/signal-lost.bmp) using the README cover as a reference for the spherical spacecraft. The game draws the score, record status and controls over the artwork. Title and results share the same 240×160 master format and guarded band loader. Other display sizes and low-memory or missing-image cases use drawn layouts.

> Use the provided Ultra Dot cover image as visual reference for the ship identity and lighting. Create finished landscape 3:2 science-fiction key art for the 'signal lost' end-of-run screen of the same arcade game. The right half contains the same unmistakably spherical silver human spacecraft, alone and drifting, turned toward camera with its slightly damaged cyan lens dim but still glowing. A restrained violet alien eclipse curves around it, a few silent stars and dust. Make the ball silhouette read instantly at 240 by 160 pixels. Place the ball’s center at x=75%, y=47%, with its entire silhouette inside the composition and roughly one-third of image width. The left 46% must be very dark, nearly black navy, with quiet negative space for high-contrast score text overlaid later. The bottom 15% also fades to black-navy for game controls. Premium cinematic game key art, bold clean shape hierarchy, metallic silver plates with cool cyan edges, deep blue-black void, subdued magenta/violet, tactile and crisp. The mood is power cut and eerie quiet. No text anywhere, no logos, no graphics overlays, no second ship in foreground, no humanoid. Full bleed, no decorative border.

```powershell
ffmpeg -i signal-lost-source.png -vf "scale=240:160:flags=lanczos" -pix_fmt bgr24 -frames:v 1 SCRIPTS/UltraDot/signal-lost.bmp
```

## RF preflight

The built-in ImageGen tool created the [RF preflight bitmap](../SCRIPTS/UltraDot/rf-hold.bmp) using the README cover as a reference for the spherical spacecraft. The bitmap is 240×160 in opaque 24-bit BMP format. On supported firmware the game draws the hold reason, model setup steps and exit control over it. It uses a drawn screen when the bitmap is unavailable. The incompatible firmware warning uses built-in drawing.

> Create full-bleed 3:2 cinematic game background art for the Ultra Dot EdgeTX radio's RF preflight hold screen. Use the provided cover solely as reference for the unmistakably round silver human ship with ceramic armor, recessed dark seams and a cyan reactor. The ship is docked quiet and intact, on the rightmost third of the frame, checked by a restrained broken amber scanning ring and distant station truss. Place its center at x=79%, y=52%, silhouette no more than 24% of full graphic width with room from right edge. A subtle purple planet limb is behind the ship, subdued metallic detail and warm amber practical lights on the right, with a very dark indigo starfield. Left 64% of the whole screen must be essentially near-black navy negative space, including upper left and middle left, with extremely faint texture so bright live text will be perfectly legible. Bottom 15% nearly black for live controls. Premium sci-fi cinematic console game artwork, quiet and alert, with a small well-defined round silhouette that survives reduction to 240×160. Keep the exact space-survival art style. No text, symbols, emblems, logos, arrows, labels, or UI. All user warnings and the title will be drawn by the game.

```powershell
ffmpeg -i rf-hold-source.png -vf "scale=240:160:flags=lanczos" -pix_fmt bgr24 -frames:v 1 SCRIPTS/UltraDot/rf-hold.bmp
```

## Arcade Cabinet Integration

Built-in ImageGen created a companion image using the standalone cover as a reference for the spacecraft and palette. The [cabinet marquee](../tools/arcade-cabinet/marquee.bmp) fits between LEVEL and HULL. The cabinet adapter requests this 120×32 bitmap through the host API.

> Create a NEW logo-free illustrated arcade marquee for Ultra Dot, using the reference image only as a style and spacecraft design reference. Keep the recognizable complete spherical human ship, with white ceramic plates, one luminous cyan core and an aqua propulsion trail. Design this specifically as a beautiful ultrawide 120-by-32 pixel HUD decal once exported, with a deep midnight navy background (#0F172B), a compact high-contrast white-blue spherical ship slightly left of center, and two restrained horizontal cyan light trails and a fine indigo planet rim flowing toward the right. Make the artwork readable at a tiny size: low visual noise, large simple highlights, polished modern sci-fi lighting. The entire subject and all important details must fit in the CENTRAL 36% vertically of the landscape image so it can be center-cropped to a 15:4 strip while keeping the whole circular ship silhouette. Outer top and bottom area should be plain dark space. Leave enough midnight navy at the left and right edges to blend into a game HUD. No text, no letters, no logos, no borders, no extra space craft.

```powershell
ffmpeg -i marquee-source.png -vf "crop=iw:trunc(iw*4/15/2)*2,scale=120:32:flags=lanczos" -pix_fmt bgr24 -frames:v 1 tools/arcade-cabinet/marquee.bmp
```

## README cover

Built-in OpenAI ImageGen created the [cover illustration](media/ultra-dot-cover.webp) with the in-game title bitmap as a visual reference. The README uses the 1440×614 WebP.

The original cover prompt predates the v0.7.8 license change.

```text
Use case: ads-marketing. Create an original polished cinematic cover illustration for the open-source space survival game Ultra Dot, for a professional GitHub README banner. Use the supplied in-game title art solely as a reference for the pearl-white spherical ship, its plating and cyan core, and for the cold cyan versus hot violet and amber palette. New wider composition, no text.

An unmistakably perfect ball-shaped human spacecraft races through a hostile alien sector, dominating the center-left as the only large primary subject. Full round outline, pearl-white curved ceramic armor segments, restrained dark seams, electric cyan reactor and a delicate cyan wake. No wings, fins, exhaust nozzles, nose, engines, or external protrusions. Viewed in dynamic three-quarter perspective. Off to the right and in the distance, a few sleek alien crescent craft fire restrained violet and amber bolts. One large, elegant circular spacetime lens bends the sparse starfield into a pinched gravitational distortion in the middle distance behind the sphere; integrated into the environment with faint optical caustics, no literal UI. Deep near-black indigo, soft cobalt nebula, subtle planet rim, tasteful negative space. High-end science-fiction key art, realistic cinematic lighting and materials, precise silhouette, visually quiet outer edges, no wall of effects, high readability at a glance.

Compose for a very wide 2.35:1 site header. Keep the complete sphere, main gravitation lens, and most important action inside the central 62% of image height for a wide center crop. Art only. No writing, logos, watermark, UI labels, framing, or false screenshot details.
```

## Gameplay gallery

The README screenshots are 480×320 frames from the v0.7.15 build review. The headless TX‑15 simulator ran at stock cadence with seed 7067. The capture starts at the title and includes the pilot's entire run.

| Frame | Time into the review video |
| --- | ---: |
| [Dead Horizon](media/ultra-dot-tx15-dead-horizon.png) | 01:15.150 |
| [Fuse Wraith](media/ultra-dot-tx15-gameplay.png) | 01:31.450 |
| [Three Body Entity](media/ultra-dot-tx15-three-body.png) | 01:46.350 |
| [Signal Lost results](media/ultra-dot-tx15-results.png) | 02:02.275 |

Use the [normal build review](../CONTRIBUTING.md#record-and-review-a-build) and pass the recorded MP4 path to FFmpeg. The example extracts Dead Horizon at the native size.

```powershell
ffmpeg -ss 75.150 -i Ultra-Dot-Playthrough.mp4 -frames:v 1 -update 1 ultra-dot-tx15-dead-horizon.png
```
