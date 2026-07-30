#!/usr/bin/env python3
"""Build deterministic pixel-treated runtime images from referenced source art.

The source files are never modified. Outputs mirror their logical resource paths
below assets/generated/pixel_runtime, and an exact res:// path map is generated for
future runtime integration.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import shutil
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Any

try:
    from PIL import Image
except ImportError as exc:  # pragma: no cover - environment-dependent message
    raise SystemExit(
        "Pillow is required. Run with the Codex workspace Python runtime or install Pillow."
    ) from exc


OUTPUT_ROOT = Path("assets/generated/pixel_runtime")
RESOURCE_RE = re.compile(r'res://assets/(?:images|icons)/[^"\'\s]+\.png')

# Hand-authored/generated pixel masters already approved during the prototype.
# Keys are the paths the runtime actually requests, including legacy art aliases.
CURATED_OVERRIDES = {
    "res://assets/images/backgrounds/battle_common.png": "res://assets/generated/pixel_prototype/battle_common_pixel_v1.png",
    "res://assets/images/backgrounds/battle_boss.png": "res://assets/generated/pixel_prototype/battle_boss_pixel_v1.png",
    "res://assets/images/backgrounds/night_final_gate.png": "res://assets/generated/pixel_prototype/night_final_gate_pixel_v1.png",
    "res://assets/images/enemies/enm_small_shadow.png": "res://assets/generated/pixel_prototype/enm_small_shadow_pixel_v1.png",
    "res://assets/images/cards/atk_strike.png": "res://assets/generated/pixel_prototype/atk_strike_pixel_v1.png",
    "res://assets/images/cards/atk_line_cut.png": "res://assets/generated/pixel_prototype/atk_line_cut_pixel_v1.png",
    "res://assets/images/cards/atk_front_break.png": "res://assets/generated/pixel_prototype/atk_heavy_strike_pixel_v1.png",
    "res://assets/images/cards/atk_heavy_strike.png": "res://assets/generated/pixel_prototype/atk_heavy_strike_pixel_v1.png",
    "res://assets/images/cards/def_defend.png": "res://assets/generated/pixel_prototype/def_defend_pixel_v1.png",
    "res://assets/images/cards/skl_tidy.png": "res://assets/generated/pixel_prototype/skl_meditation_pixel_v1.png",
    "res://assets/images/cards/skl_meditation.png": "res://assets/generated/pixel_prototype/skl_meditation_pixel_v1.png",
    "res://assets/images/cards/skl_breath.png": "res://assets/generated/pixel_prototype/skl_breath_pixel_v1.png",
    "res://assets/images/cards/mem_keyhole.png": "res://assets/generated/pixel_prototype/mem_keyhole_pixel_v1.png",
    "res://assets/images/key/key_title.png": "res://assets/generated/pixel_prototype/title_background_pixel_v1.png",
    "res://assets/images/key/title1.png": "res://assets/generated/pixel_prototype/title_background_pixel_v1.png",
    "res://assets/images/key/logo.png": "res://assets/generated/pixel_prototype/title_emblem_pixel_v1.png",
}

# Highest-value manual review queue after deterministic conversion. These are
# not build failures: they are the first candidates for bespoke pixel artwork.
QUALITY_REVIEW_PRIORITY = [
    ("res://assets/images/events/night/ev_night_abandoned_station.png", 100, "missing bespoke event art; currently uses night corridor fallback"),
    ("res://assets/images/events/night/ev_night_half_open_locker.png", 100, "missing bespoke event art; currently uses night corridor fallback"),
    ("res://assets/images/events/night/ev_night_receding_footsteps.png", 100, "missing bespoke event art; currently uses night corridor fallback"),
    ("res://assets/images/events/night/ev_night_wheelchair_tracks.png", 100, "missing bespoke event art; currently uses night corridor fallback"),
    ("res://assets/images/bosses/boss5_key_red_ward.png", 95, "very low foreground luminance in a large boss slot"),
    ("res://assets/images/bosses/boss5_keyring_shadow.png", 94, "low foreground luminance and fine key silhouettes"),
    ("res://assets/images/bosses/boss4_endless_corridor.png", 93, "dark nested architecture loses depth at battle scale"),
    ("res://assets/images/bosses/boss7_fiction_smile.png", 92, "dark fine linework is vulnerable to palette reduction"),
    ("res://assets/images/bosses/boss1_alley_shadow.png", 91, "dark cloak silhouette needs battle-background contrast review"),
    ("res://assets/images/bosses/boss7_normal_denial.png", 90, "narrow pale silhouette needs edge cleanup at battle scale"),
    ("res://assets/images/bosses/boss1_alley_caller.png", 89, "cloth fringe and thin limbs need edge cleanup"),
    ("res://assets/images/bosses/boss4_corridor_gate.png", 88, "dense mechanical rim needs sprite-scale readability review"),
    ("res://assets/images/backgrounds/night_classroom.png", 87, "low-contrast full-screen background"),
    ("res://assets/images/backgrounds/night_phone.png", 86, "large dark areas may merge with HUD scrim"),
    ("res://assets/images/backgrounds/yoru.png", 85, "legacy full-screen fallback with low visual specificity"),
    ("res://assets/images/backgrounds/night_stairwell.png", 83, "large flat dark wall needs pixel-cluster review"),
    ("res://assets/images/backgrounds/battle_elite.png", 81, "frequent large-area elite background"),
    ("res://assets/images/backgrounds/battle_final_normal.png", 80, "ending-route battle background deserves bespoke polish"),
]


@dataclass(frozen=True)
class Profile:
    master_max: int
    output_max: int
    colors: int


PROFILES = {
    "background": Profile(640, 1280, 48),
    "event": Profile(640, 1280, 48),
    "ending": Profile(640, 1280, 48),
    "card": Profile(160, 640, 32),
    "enemy": Profile(128, 256, 32),
    "boss": Profile(256, 512, 40),
    "relic": Profile(32, 32, 16),
    "icon": Profile(32, 64, 16),
    "card_frame": Profile(192, 384, 24),
    "ui": Profile(640, 1280, 32),
    "key": Profile(640, 1280, 32),
}


@dataclass
class Reference:
    logical_path: str
    source_path: str
    category: str
    reason: str
    fallback: bool = False
    curated: bool = False


def load_json(path: Path) -> Any:
    with path.open("r", encoding="utf-8") as handle:
        return json.load(handle)


def res_to_path(root: Path, resource_path: str) -> Path:
    if not resource_path.startswith("res://"):
        raise ValueError(f"not a Godot resource path: {resource_path}")
    return root / resource_path.removeprefix("res://")


def path_to_res(root: Path, path: Path) -> str:
    return "res://" + path.relative_to(root).as_posix()


def inferred_path(group: str, item_id: str) -> str:
    return f"res://assets/images/{group}/{item_id}.png"


def add_reference(
    refs: dict[str, Reference], logical: str, source: str, category: str, reason: str,
    fallback: bool = False,
    curated: bool = False,
) -> None:
    current = refs.get(logical)
    candidate = Reference(logical, source, category, reason, fallback, curated)
    if current is None or (current.fallback and not candidate.fallback):
        refs[logical] = candidate


def collect_references(root: Path) -> tuple[list[Reference], list[dict[str, str]]]:
    refs: dict[str, Reference] = {}
    unresolved: list[dict[str, str]] = []

    for filename in ("cards.json", "cards_expansion.json", "curses.json"):
        for item in load_json(root / "data" / filename):
            logical = inferred_path("cards", str(item["id"]))
            source = str(item.get("image_path", logical))
            add_reference(refs, logical, source, "card", f"data/{filename}:{item['id']}", source != logical)

    for filename in ("enemies.json", "enemies_expansion.json"):
        for item in load_json(root / "data" / filename):
            logical = str(item.get("image_path", inferred_path("enemies", str(item["id"]))))
            add_reference(refs, logical, logical, "enemy", f"data/{filename}:{item['id']}")

    for item in load_json(root / "data/bosses.json"):
        logical = str(item.get("image_path", inferred_path("bosses", str(item["id"]))))
        add_reference(refs, logical, logical, "boss", f"data/bosses.json:{item['id']}")

    for item in load_json(root / "data/relics.json"):
        logical = inferred_path("relics", str(item["id"]))
        source = str(item.get("image_path", logical))
        add_reference(refs, logical, source, "relic", f"data/relics.json:{item['id']}", source != logical)

    for filename, subdir, fallback in (
        ("events_day.json", "day", "res://assets/images/backgrounds/day_corridor.png"),
        ("events_night.json", "night", "res://assets/images/backgrounds/night_corridor.png"),
    ):
        for item in load_json(root / "data" / filename):
            logical = inferred_path(f"events/{subdir}", str(item["id"]))
            source = logical if res_to_path(root, logical).is_file() else fallback
            add_reference(refs, logical, source, "event", f"data/{filename}:{item['id']}", source != logical)

    endings = load_json(root / "data/ending_texts.json")
    for ending_id in endings:
        logical = inferred_path("endings", str(ending_id))
        add_reference(refs, logical, logical, "ending", f"data/ending_texts.json:{ending_id}")

    # Literal paths catch static UI resources without coupling this tool to main.gd.
    for gd_path in sorted((root / "scripts").rglob("*.gd")):
        text = gd_path.read_text(encoding="utf-8")
        for logical in sorted(set(RESOURCE_RE.findall(text))):
            if "/generated/" in logical:
                continue
            category = categorize(logical)
            if res_to_path(root, logical).is_file():
                add_reference(refs, logical, logical, category, f"code:{gd_path.relative_to(root)}")

    # Dynamic paths in the UI are intentionally covered by their finite asset sets.
    for base in (root / "assets/icons", root / "assets/images/backgrounds", root / "assets/images/card_frames", root / "assets/images/ui", root / "assets/images/key"):
        for source_path in sorted(base.rglob("*.png")):
            logical = path_to_res(root, source_path)
            add_reference(refs, logical, logical, categorize(logical), f"runtime-group:{base.relative_to(root)}")

    for ref in refs.values():
        if not res_to_path(root, ref.source_path).is_file():
            unresolved.append({"logical_path": ref.logical_path, "source_path": ref.source_path, "reason": ref.reason})

    for logical, source in CURATED_OVERRIDES.items():
        if logical not in refs:
            continue
        if not res_to_path(root, source).is_file():
            unresolved.append({"logical_path": logical, "source_path": source, "reason": "curated override"})
            continue
        current = refs[logical]
        refs[logical] = Reference(logical, source, current.category, "curated-pixel-prototype", current.fallback, True)

    return sorted(refs.values(), key=lambda ref: ref.logical_path), unresolved


def categorize(resource_path: str) -> str:
    if "/backgrounds/" in resource_path:
        return "background"
    if "/events/" in resource_path:
        return "event"
    if "/endings/" in resource_path:
        return "ending"
    if "/cards/" in resource_path:
        return "card"
    if "/enemies/" in resource_path:
        return "enemy"
    if "/bosses/" in resource_path:
        return "boss"
    if "/relics/" in resource_path:
        return "relic"
    if "/icons/" in resource_path:
        return "icon"
    if "/card_frames/" in resource_path:
        return "card_frame"
    if "/key/" in resource_path:
        return "key"
    return "ui"


def fit_size(size: tuple[int, int], max_dimension: int, allow_upscale: bool) -> tuple[int, int]:
    width, height = size
    scale = max_dimension / max(width, height)
    if not allow_upscale:
        scale = min(scale, 1.0)
    return max(1, round(width * scale)), max(1, round(height * scale))


def quantize_rgba(image: Image.Image, colors: int) -> Image.Image:
    rgba = image.convert("RGBA")
    alpha = rgba.getchannel("A")
    rgb = rgba.convert("RGB").quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    result = rgb.convert("RGBA")
    result.putalpha(alpha)
    return result


def convert_image(source: Path, output: Path, profile: Profile, curated: bool = False) -> dict[str, Any]:
    if curated:
        output.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, output)
        with Image.open(source) as opened:
            size = list(opened.size)
        return {"source_size": size, "master_size": size, "output_size": size, "colors": None}
    with Image.open(source) as opened:
        original = opened.convert("RGBA")
        original_size = original.size
        master_size = fit_size(original_size, profile.master_max, allow_upscale=False)
        master = original.resize(master_size, Image.Resampling.NEAREST)
        master = quantize_rgba(master, profile.colors)
        output_size = fit_size(original_size, profile.output_max, allow_upscale=False)
        output_image = master.resize(output_size, Image.Resampling.NEAREST)
        output.parent.mkdir(parents=True, exist_ok=True)
        output_image.save(output, format="PNG", optimize=True)
    return {
        "source_size": list(original_size),
        "master_size": list(master_size),
        "output_size": list(output_size),
        "colors": profile.colors,
    }


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def output_path_for(root: Path, logical_path: str) -> Path:
    relative = Path(logical_path.removeprefix("res://assets/"))
    return root / OUTPUT_ROOT / relative


def write_gd_map(path: Path, mapping: dict[str, str]) -> None:
    lines = [
        "# Generated by scripts/dev/build_pixel_assets.py. Do not edit by hand.",
        "class_name PixelAssetMap",
        "extends RefCounted",
        "",
        "const PATHS: Dictionary = {",
    ]
    for source, output in sorted(mapping.items()):
        lines.append(f'\t{json.dumps(source, ensure_ascii=False)}: {json.dumps(output, ensure_ascii=False)},')
    lines.extend([
        "}",
        "",
        "static func remap(path: String) -> String:",
        "\treturn str(PATHS.get(path, path))",
        "",
    ])
    path.write_text("\n".join(lines), encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--verify-only", action="store_true", help="verify generated outputs and hashes without rebuilding")
    args = parser.parse_args()
    root = args.root.resolve()
    output_root = root / OUTPUT_ROOT
    output_root.mkdir(parents=True, exist_ok=True)

    references, unresolved = collect_references(root)
    if unresolved:
        print(json.dumps({"unresolved": unresolved}, ensure_ascii=False, indent=2), file=sys.stderr)
        return 2

    manifest_path = output_root / "pixel_asset_manifest.json"
    if args.verify_only:
        if not manifest_path.is_file():
            print(f"missing manifest: {manifest_path}", file=sys.stderr)
            return 3
        manifest = load_json(manifest_path)
        errors = []
        entries = manifest.get("entries", [])
        expected_paths = {ref.logical_path for ref in references}
        manifest_paths = {entry["logical_path"] for entry in entries}
        for logical in sorted(expected_paths - manifest_paths):
            errors.append(f"reference missing from manifest: {logical}")
        for logical in sorted(manifest_paths - expected_paths):
            errors.append(f"stale manifest reference: {logical}")
        for entry in entries:
            source = res_to_path(root, entry["source_path"])
            output = res_to_path(root, entry["output_path"])
            if not source.is_file():
                errors.append(f"missing source: {entry['source_path']}")
            elif sha256(source) != entry["source_sha256"]:
                errors.append(f"source changed; rebuild required: {entry['source_path']}")
            if not output.is_file():
                errors.append(f"missing output: {entry['output_path']}")
            elif sha256(output) != entry["output_sha256"]:
                errors.append(f"hash mismatch: {entry['output_path']}")
        if errors:
            print("\n".join(errors), file=sys.stderr)
            return 4
        print(f"Pixel asset verification: ok ({len(entries)} logical paths)")
        return 0

    entries = []
    mapping: dict[str, str] = {}
    for ref in references:
        source = res_to_path(root, ref.source_path)
        output = output_path_for(root, ref.logical_path)
        profile = PROFILES[ref.category]
        details = convert_image(source, output, profile, ref.curated)
        output_res = path_to_res(root, output)
        mapping[ref.logical_path] = output_res
        entries.append({
            "logical_path": ref.logical_path,
            "source_path": ref.source_path,
            "output_path": output_res,
            "category": ref.category,
            "reason": ref.reason,
            "uses_fallback_or_alias": ref.fallback,
            "uses_curated_pixel_master": ref.curated,
            "source_sha256": sha256(source),
            "output_sha256": sha256(output),
            **details,
        })

    counts: dict[str, int] = {}
    for entry in entries:
        counts[entry["category"]] = counts.get(entry["category"], 0) + 1
    manifest = {
        "format_version": 1,
        "generator": "scripts/dev/build_pixel_assets.py",
        "method": "nearest-neighbor downscale, no-dither limited-color quantization, nearest-neighbor runtime resize",
        "output_root": path_to_res(root, output_root),
        "logical_path_count": len(entries),
        "category_counts": dict(sorted(counts.items())),
        "fallback_or_alias_count": sum(bool(entry["uses_fallback_or_alias"]) for entry in entries),
        "curated_pixel_master_count": sum(bool(entry["uses_curated_pixel_master"]) for entry in entries),
        "entries": entries,
        "path_map": mapping,
    }
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    write_gd_map(output_root / "pixel_asset_map.gd", mapping)
    review_entries = []
    by_logical = {entry["logical_path"]: entry for entry in entries}
    for logical_path, score, reason in QUALITY_REVIEW_PRIORITY:
        entry = by_logical[logical_path]
        review_entries.append({
            "priority_score": score,
            "logical_path": logical_path,
            "output_path": entry["output_path"],
            "category": entry["category"],
            "reason": reason,
            "uses_fallback_or_alias": entry["uses_fallback_or_alias"],
        })
    (output_root / "pixel_quality_audit.json").write_text(
        json.dumps({
            "format_version": 1,
            "scope": f"{len(entries)} generated logical paths",
            "status": "valid automatic conversion; manual polish recommended",
            "curated_pixel_master_count": manifest["curated_pixel_master_count"],
            "manual_review_top_20": review_entries,
        }, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"Pixel asset build: ok ({len(entries)} logical paths, {sum(counts.values())} outputs)")
    for category, count in sorted(counts.items()):
        print(f"  {category}: {count}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
