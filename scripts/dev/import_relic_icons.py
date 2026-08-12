#!/usr/bin/env python3
"""Normalize relic source images into centered 32x32 pixel-art UI assets."""

from pathlib import Path
import argparse

from PIL import Image


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", nargs="?", default="/Users/tozawa/Desktop/free_icon")
    parser.add_argument("output", nargs="?", default="assets/images/relics")
    args = parser.parse_args()
    source = Path(args.source)
    output = Path(args.output)
    output.mkdir(parents=True, exist_ok=True)

    for source_path in sorted(source.glob("*.png")):
        image = Image.open(source_path).convert("RGBA")
        alpha_bbox = image.getchannel("A").getbbox()
        if alpha_bbox is None:
            raise ValueError(f"source image is fully transparent: {source_path}")
        image = image.crop(alpha_bbox)
        image.thumbnail((28, 28), Image.Resampling.NEAREST)
        canvas = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        offset = ((32 - image.width) // 2, (32 - image.height) // 2)
        canvas.alpha_composite(image, offset)
        canvas.save(output / source_path.name, optimize=True)


if __name__ == "__main__":
    main()
