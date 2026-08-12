#!/usr/bin/env python3
"""Import the selected Effect Lab MP3 files and trim long interaction cues."""

from __future__ import annotations

import argparse
import array
import shutil
import subprocess
import tempfile
import wave
from pathlib import Path


CATEGORIES = {
    "ui": [
        "se_ui_hover", "se_ui_confirm", "se_ui_cancel", "se_ui_locked",
        "se_ui_panel_open", "se_save_complete",
    ],
    "progression": [
        "se_map_node_select", "se_day_action", "se_event_choice", "se_rest_heal",
        "se_shop_purchase", "se_card_remove", "se_card_upgrade",
    ],
    "reward": ["se_reward_open", "se_reward_card", "se_reward_relic", "se_mp_gain"],
    "battle": [
        "se_battle_start", "se_card_draw", "se_card_shuffle", "se_card_attack",
        "se_card_skill", "se_card_power", "se_card_memory", "se_card_exhaust",
        "se_turn_end", "se_block_gain", "se_block_break", "se_hp_damage_player",
        "se_hp_damage_enemy", "se_heal", "se_status_buff", "se_status_debuff",
        "se_enemy_intent", "se_enemy_attack", "se_enemy_defend", "se_enemy_defeat",
        "se_battle_victory", "se_battle_defeat",
    ],
    "memory": [
        "se_backflow_trigger", "se_memory_seal", "se_memory_touch", "se_memory_write",
        "se_final_gate_open", "se_ending_reveal",
    ],
}

# Keep the opening transient and enough tail to read clearly without delaying play.
TRIM_SECONDS = {
    "se_backflow_trigger": 2.40,
    "se_map_node_select": 0.90,
    "se_card_upgrade": 1.50,
    "se_card_memory": 1.30,
    "se_memory_write": 1.50,
    "se_battle_start": 1.50,
}


def trim_to_wav(source: Path, destination: Path, duration_seconds: float) -> None:
    with tempfile.TemporaryDirectory(prefix="cogame_se_") as temp_dir:
        decoded = Path(temp_dir) / "decoded.wav"
        subprocess.run(
            ["/usr/bin/afconvert", str(source), str(decoded), "-f", "WAVE", "-d", "LEI16@48000"],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        with wave.open(str(decoded), "rb") as reader:
            params = reader.getparams()
            frame_count = min(params.nframes, int(params.framerate * duration_seconds))
            samples = array.array("h")
            samples.frombytes(reader.readframes(frame_count))

        fade_frames = min(int(params.framerate * 0.12), frame_count)
        fade_samples = fade_frames * params.nchannels
        fade_start = max(0, len(samples) - fade_samples)
        for index in range(fade_start, len(samples)):
            remaining = len(samples) - index
            samples[index] = int(samples[index] * remaining / max(1, fade_samples))

        destination.parent.mkdir(parents=True, exist_ok=True)
        with wave.open(str(destination), "wb") as writer:
            writer.setparams(params._replace(nframes=0))
            writer.writeframes(samples.tobytes())


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", required=True, type=Path)
    parser.add_argument("--destination", required=True, type=Path)
    args = parser.parse_args()

    imported = 0
    missing = []
    for category, ids in CATEGORIES.items():
        for sound_id in ids:
            source = args.source / f"{sound_id}.mp3"
            if not source.exists():
                missing.append(sound_id)
                continue
            destination_dir = args.destination / category
            destination_dir.mkdir(parents=True, exist_ok=True)
            if sound_id in TRIM_SECONDS:
                trim_to_wav(source, destination_dir / f"{sound_id}.wav", TRIM_SECONDS[sound_id])
            else:
                shutil.copy2(source, destination_dir / source.name)
            imported += 1

    print(f"Imported {imported} SE files")
    if missing:
        print("Missing: " + ", ".join(missing))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
