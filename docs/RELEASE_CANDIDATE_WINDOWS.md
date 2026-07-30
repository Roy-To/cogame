# Windows Pixel Release Candidate

## Product target

- Platform: Windows x86-64
- Runtime canvas: 1280x720, landscape
- Presentation: full pixel-art runtime (`pixel_art_prototype` export feature)
- Font: x12y16pxMaruMonica for pixel UI
- Package: embedded PCK executable with notices and font licenses beside it

## Rebuild

```bash
python3 scripts/dev/build_pixel_assets.py --verify-only
scripts/dev/pixel_landscape_qa.sh
scripts/dev/check.sh
COGAME_WINDOWS_EXPORT=1 scripts/dev/windows_release_check.sh
scripts/dev/package_windows_release.sh
```

The pixel asset verification requires Pillow. When the system Python does not provide it, use the Codex workspace Python runtime documented in `scripts/dev/requirements-pixel-assets.txt`.

## Required distribution files

- `CoGame.exe`
- `THIRD_PARTY_NOTICES.txt`
- `licenses/OFL-NotoSansJP.txt`
- `licenses/x12y16pxMaruMonica_LICENSE.txt`

Distribute these files together. Save data and settings are written below Godot's platform-specific `user://` directory and are not stored beside the executable.

## Release gates

- Pixel manifest has no missing logical image path.
- All fourteen phases render at 1280x720.
- Battle boundary cases cover one to ten cards and one to five enemies.
- Card focus, card play, attack, damage, defeat, and pile controls pass.
- Normal 1280x720 and portrait 540x900 regression captures pass.
- Windows executable has an x86-64 PE header.
- Release PCK contains pixel runtime assets, data, audio, fonts, ending text, and notices.
- Development scripts and workspace artifacts are absent from the product package.

## Current distribution artifact

- Package: `build/releases/CoGame-Windows-x86_64-pixel.zip`
- Package size: approximately 66.7 MiB
- SHA-256: `cf6c3b4d9e2233f3ded4a8d8eeed87dea2fbd6c708de8172c1b7731c962299de`
- Unpacked executable: 139,821,048 bytes
- Built and audited: 2026-07-29

The Windows preset excludes the original high-resolution `assets/images` and `assets/icons` trees. The embedded PCK contains 401 generated runtime pixel paths, three bespoke interactive UI maps, and the curated prototype assets. Two unreferenced legacy UI maps are excluded, and no original high-resolution PNG imports are included.

## Current Web artifacts

- Browser package: `build/releases/CoGame-Web-trial-20260729.zip`
- Browser SHA-256: `5d673f32f8701d3650f2785cea389cb7459c7dd242ba5e8a98d6583e016a7fa6`
- itch package: `build/releases/CoGame-Web-trial-20260729-itch.zip`
- itch SHA-256: `3b1366a18fdd56ad7d240eeb27a35233c13c61def896496d631db8fa7548c9b8`
- Web PCK excludes `scripts/dev/` and workspace artifacts.
