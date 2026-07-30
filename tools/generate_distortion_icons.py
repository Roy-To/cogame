#!/usr/bin/env python3
"""Generate the 11 deterministic distortion HUD icons for Memory Night."""

from __future__ import annotations

import math
import random
import zipfile
from pathlib import Path

from PIL import Image, ImageCms, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "icons" / "memory"
SHEET = OUT / "distortion_contact_sheet.png"
ZIP_PATH = ROOT / "artifacts" / "MemoryNight_distortion_icons.zip"
LOGICAL = 32
SCALE = 2

BASE = [
    (36, 78, 118, 255),
    (57, 121, 184, 255),
    (76, 150, 201, 255),
    (121, 205, 232, 255),
    (101, 185, 212, 255),
]

DISTORTION = [
    (204, 132, 153, 255), # dusty pink
    (126, 81, 151, 255),  # muted violet
    (185, 92, 143, 255),  # magenta rose
    (139, 66, 135, 255),  # red violet
    (105, 190, 194, 255), # blue green
    (199, 175, 77, 255),  # tarnished yellow
    (133, 174, 84, 255),  # muted yellow green
    (89, 120, 182, 255),  # chromatic blue
]

PROGRESS = [0.0, 0.04, 0.09, 0.17, 0.27, 0.41, 0.53, 0.66, 0.77, 0.88, 0.95]


def heart_mask() -> set[tuple[int, int]]:
    """A fixed, hand-tuned 32px heart silhouette shared by every frame."""
    spans: dict[int, list[tuple[int, int]]] = {
        3: [(7, 13), (18, 24)],
        4: [(5, 14), (17, 26)],
        5: [(4, 27)],
        6: [(3, 28)],
        7: [(2, 29)],
        8: [(2, 29)],
        9: [(2, 29)],
        10: [(2, 29)],
        11: [(2, 29)],
        12: [(2, 29)],
        13: [(3, 28)],
        14: [(3, 28)],
        15: [(4, 27)],
        16: [(4, 27)],
        17: [(5, 26)],
        18: [(5, 26)],
        19: [(6, 25)],
        20: [(6, 25)],
        21: [(7, 24)],
        22: [(8, 23)],
        23: [(9, 22)],
        24: [(10, 21)],
        25: [(11, 20)],
        26: [(12, 19)],
        27: [(13, 18)],
        28: [(14, 17)],
        29: [(15, 16)],
    }
    result: set[tuple[int, int]] = set()
    for y, row in spans.items():
        for x0, x1 in row:
            result.update((x, y) for x in range(x0, x1 + 1))
    return result


MASK = heart_mask()


def is_edge(x: int, y: int) -> bool:
    return any((x + dx, y + dy) not in MASK for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))


def distortion_order() -> dict[tuple[int, int], float]:
    """Stable organic field; its rank makes the colour invasion cumulative."""
    rng = random.Random(41027)
    values: list[tuple[float, tuple[int, int]]] = []
    for x, y in MASK:
        if is_edge(x, y):
            continue
        wave = (
            0.9 * math.sin(x * 0.58 + y * 0.31)
            + 0.7 * math.cos(x * 0.27 - y * 0.71)
            + 0.45 * math.sin(math.hypot(x - 17, y - 15) * 1.15)
            + rng.uniform(-0.38, 0.38)
        )
        # Infection begins subtly near the upper-right interior.
        wave += 0.035 * x - 0.014 * y
        values.append((wave, (x, y)))
    values.sort(reverse=True)
    n = max(1, len(values) - 1)
    return {pos: i / n for i, (_, pos) in enumerate(values)}


ORDER = distortion_order()


def base_colour(x: int, y: int) -> tuple[int, int, int, int]:
    # Crisp stepped shading, never a blurred gradient.
    if x <= 5 or y >= 25:
        return BASE[1]
    if x <= 9 or y >= 22:
        return BASE[2]
    if (x + 2 * y) % 11 == 0:
        return BASE[4]
    if x + y < 23 or (x - y) % 13 == 0:
        return BASE[3]
    return BASE[2]


def warped_colour(x: int, y: int, level: int) -> tuple[int, int, int, int]:
    unlocked = 2 if level <= 2 else 4 if level <= 4 else 6 if level <= 6 else 8
    band = (
        int(abs(math.sin(x * 0.71 + y * 0.43) * 5.0))
        + (x // 3)
        + (y // 4)
        + level
    ) % unlocked
    return DISTORTION[band]


CRACK_MAIN = [(18, 8), (17, 10), (18, 12), (16, 14), (17, 16), (15, 18), (16, 20), (14, 22)]
CRACK_BRANCH = [(16, 14), (14, 13), (13, 12), (12, 12), (15, 18), (13, 19), (12, 20)]
VOID_PIXELS = [(6, 10), (25, 13), (9, 20), (20, 24), (15, 27)]


def frame(level: int) -> Image.Image:
    im = Image.new("RGBA", (LOGICAL, LOGICAL), (0, 0, 0, 0))
    px = im.load()

    for x, y in MASK:
        if is_edge(x, y):
            px[x, y] = BASE[0]
        else:
            px[x, y] = warped_colour(x, y, level) if ORDER[(x, y)] < PROGRESS[level] else base_colour(x, y)

    # Small, cumulative reality fractures from the midpoint onward.
    if level >= 5:
        count = 2 + (level - 5)
        for x, y in CRACK_MAIN[:count]:
            if (x, y) in MASK:
                px[x, y] = (9, 17, 29, 255)
    if level >= 8:
        for x, y in CRACK_BRANCH[: 2 + (level - 8) * 2]:
            if (x, y) in MASK:
                px[x, y] = (9, 17, 29, 255)

    # A restrained horizontal chromatic echo, while preserving the base mask.
    if level >= 7:
        echo = DISTORTION[2 if level < 9 else 5]
        echo_positions = [(29, 8), (29, 9), (28, 14), (27, 17), (24, 22)]
        for x, y in echo_positions[: level - 6]:
            if x + 1 < LOGICAL:
                px[x + 1, y] = echo
    if level >= 9:
        for x, y in VOID_PIXELS[: 2 + (level - 9) * 3]:
            if (x, y) in MASK:
                px[x, y] = (0, 0, 0, 0)

    return im.resize((64, 64), Image.Resampling.NEAREST)


def srgb_profile() -> bytes:
    return ImageCms.ImageCmsProfile(ImageCms.createProfile("sRGB")).tobytes()


def make_contact_sheet(images: list[Image.Image], profile: bytes) -> Image.Image:
    gap = 4
    top = 8
    width = gap + len(images) * (64 + gap)
    sheet = Image.new("RGBA", (width, 88), (12, 19, 29, 255))
    draw = ImageDraw.Draw(sheet)
    # Pixel checkerboard makes alpha immediately visible.
    for y in range(0, 72, 8):
        for x in range(0, width, 8):
            c = (31, 43, 57, 255) if (x // 8 + y // 8) % 2 else (46, 59, 73, 255)
            draw.rectangle((x, y, x + 7, y + 7), fill=c)
    font = ImageFont.load_default()
    for i, icon in enumerate(images):
        x = gap + i * (64 + gap)
        sheet.alpha_composite(icon, (x, top))
        label = f"{i:02d}"
        box = draw.textbbox((0, 0), label, font=font)
        tw = box[2] - box[0]
        draw.text((x + (64 - tw) // 2, 74), label, font=font, fill=(200, 211, 220, 255))
    sheet.save(SHEET, icc_profile=profile, dpi=(72, 72))
    return sheet


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    ZIP_PATH.parent.mkdir(parents=True, exist_ok=True)
    profile = srgb_profile()
    images: list[Image.Image] = []
    paths: list[Path] = []
    for level in range(11):
        icon = frame(level)
        path = OUT / f"distortion_{level:02d}.png"
        icon.save(path, icc_profile=profile, dpi=(72, 72))
        images.append(icon)
        paths.append(path)
    make_contact_sheet(images, profile)

    with zipfile.ZipFile(ZIP_PATH, "w", compression=zipfile.ZIP_DEFLATED) as archive:
        for path in paths:
            archive.write(path, path.relative_to(ROOT))
        archive.write(SHEET, Path("preview") / SHEET.name)

    print(f"generated {len(paths)} icons")
    print(SHEET)
    print(ZIP_PATH)


if __name__ == "__main__":
    main()
