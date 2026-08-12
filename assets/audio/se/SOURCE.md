# SE source

The sound effects in this directory were downloaded from 効果音ラボ:

- https://soundeffect-lab.info/
- License checked: 2026-07-19
- Commercial game use and modification are permitted; attribution is optional.
- Redistribution as a sound library, AI training use, and exclusive registration such as Content ID are prohibited.

Six long interaction cues are decoded to 48 kHz WAV, shortened, and faded out by
`scripts/dev/import_se_assets.py`. The remaining prototype sources stay as the
original MP3 files to avoid an additional lossy encode.
