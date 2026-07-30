# Pixel Art Direction

## Status

This is the visual target for the full-pixel-art conversion. The current implementation is an opt-in vertical slice so the existing release presentation remains available while assets are replaced. Battle, day, night route, event/story, reward, shop, rest, and ending phases now use dedicated no-scroll layouts at 1280x720. The normal and portrait presentations remain available while the conversion proceeds phase by phase.

Enable the prototype locally with:

```bash
COGAME_PIXEL_ART_PROTOTYPE=1 /Applications/Godot.app/Contents/MacOS/Godot --path /Users/tozawa/Documents/cogame
```

The same mode can be enabled in an export with the custom feature `pixel_art_prototype`.

## Rendering Grid

- Runtime canvas: 1280x720.
- Art grid: 640x360, displayed at an integer 2x scale.
- Background master: 640x360; runtime PNG: 1280x720 using nearest-neighbor scaling.
- Card illustration master: 160x104; runtime PNG: 640x416 using nearest-neighbor scaling.
- Common enemy target: 128x128 to 256x256 with a transparent background.
- Icons: 16x16, 24x24, or 32x32.
- UI borders: 2 runtime pixels, square corners, no anti-aliasing.
- Texture filtering: nearest-neighbor for every pixel-art surface.

The application remains at 1280x720 rather than rendering the entire UI at 640x360. This preserves enough space for Japanese card text while keeping art on a consistent integer pixel grid.

## Visual Language

- Deep navy and charcoal form the base.
- Hospital gray-green identifies the environment.
- Dirty ivory is used for paper, memory, and keyhole motifs.
- Cold cyan is reserved for defense, MP, and interactive highlights.
- Rusty red is reserved for attacks, damage, and immediate danger.
- Lighting is clinical, cold, and restrained. Avoid bloom, soft blur, smooth gradients, and photorealistic texture.
- Horror should be eerie and melancholic rather than graphic.

## Battle Composition

The target battle screen keeps all essential information visible without scrolling:

1. Compact resource HUD at the top.
2. Enemy formation, HP, and intent in the center.
3. Five-card hand and battle controls at the bottom.

The approved composition reference is `artifacts/pixel_art_direction/battle_ui_mockup_v1.png`.

The first complete-pass implementation uses a hybrid information model:

- The battlefield scale, compact top resources, bottom hand dock, and side controls follow the approved mockup.
- Cards retain two to three lines of direct Japanese effect text during normal play.
- Selecting a card expands it over the battlefield and exposes the full effect text before drag-to-play.
- One or two enemies use the largest presentation; three enemies share a single front row; four or five enemies use scaled front/back rows.
- Hands up to five cards use full spacing. Larger hands overlap inside the center hand region while preserving the left and right control rails.

## Prototype Assets

- `assets/generated/pixel_prototype/battle_common_pixel_v1.png`
- `assets/generated/pixel_prototype/enm_small_shadow_pixel_v1.png`
- `assets/generated/pixel_prototype/atk_strike_pixel_v1.png`
- `assets/generated/pixel_prototype/atk_line_cut_pixel_v1.png`
- `assets/generated/pixel_prototype/atk_heavy_strike_pixel_v1.png`
- `assets/generated/pixel_prototype/def_defend_pixel_v1.png`
- `assets/generated/pixel_prototype/skl_meditation_pixel_v1.png`
- `assets/generated/pixel_prototype/skl_breath_pixel_v1.png`
- `assets/generated/pixel_prototype/mem_keyhole_pixel_v1.png`
- `assets/generated/pixel_prototype/title_background_pixel_v1.png`
- `assets/generated/pixel_prototype/title_emblem_pixel_v1.png`

Generated source images and low-resolution masters are retained under `artifacts/pixel_art_direction/` for iteration.

The release candidate also includes a deterministic pixel conversion pipeline at `scripts/dev/build_pixel_assets.py`. It mirrors every runtime image under `assets/generated/pixel_runtime/`; the current manifest covers 391 logical paths with no missing references. Backgrounds, cards, enemies, bosses, events, endings, relics, card frames, and UI icons use category-specific nearest-neighbor masters and limited palettes.

## Font Requirements

The selected Japanese pixel font is `x12y16pxMaruMonica` (MaruMonica), version 2025-09-03 by hicc. The supplied license permits bundling the TTF in a released game, commercial use, and modification; credit is optional. The original license text is retained at `assets/fonts/x12y16pxMaruMonica_LICENSE.txt`.

- Pixel mode uses MaruMonica with antialiasing and subpixel positioning disabled.
- Normal mode continues to use Noto Sans JP.
- Card body text uses at least 16 runtime pixels; card names and HUD text use 18 to 20 pixels.
- The font contains more than 8,000 glyphs, including JIS first- and second-level kanji and gamepad symbols in the Unicode private-use area.

## Conversion Order

1. [Done] Finalize the first battle HUD, enemy area, and five-card hand layout.
2. [Done] Produce universal pixel card frames for Attack, Skill, Power, Memory, and Curse.
3. [In progress] Convert common battle background, starter cards, and tutorial enemies. The full twelve-card starter deck and first common enemy are converted.
4. [Done] Convert the title, day hub, night map, events, rewards, shop, rest, and endings to their first horizontal runtime layouts.
5. Batch the remaining cards, enemies, bosses, relics, and icons only after the vertical slice passes readability tests.

## Landscape QA

Run `scripts/dev/pixel_landscape_qa.sh` to capture all fourteen game phases plus seven battle stress cases at 1280x720. The output covers one to ten cards, one to five enemies, card focus, attack, damage, and defeat effects. Each capture uses an isolated QA save slot so test state does not leak between screenshots.

Run `scripts/dev/windows_release_check.sh` for package-content and portability checks. Set `COGAME_WINDOWS_EXPORT=1` to build and validate the x86-64 Windows executable, PE header, bundled notices, and font licenses.
