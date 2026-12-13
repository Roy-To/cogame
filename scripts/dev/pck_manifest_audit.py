#!/usr/bin/env python3
"""Print the embedded file table of a Godot 4 PCK as path<TAB>size<TAB>flags."""

from __future__ import annotations

import argparse
import json
import signal
import struct
from pathlib import Path


PCK_MAGIC = b"GDPC"
PACK_REL_FILEBASE = 2
MAX_PATH_BYTES = 1024 * 1024
signal.signal(signal.SIGPIPE, signal.SIG_DFL)


def read_exact(handle, size: int) -> bytes:
    value = handle.read(size)
    if len(value) != size:
        raise ValueError("truncated PCK")
    return value


def read_u32(handle) -> int:
    return struct.unpack("<I", read_exact(handle, 4))[0]


def read_u64(handle) -> int:
    return struct.unpack("<Q", read_exact(handle, 8))[0]


def release_texts(root: Path) -> dict[str, bytes]:
    catalog = "data/ending_texts.json"
    texts = {catalog: (root / catalog).read_bytes()}
    endings = json.loads(texts[catalog])
    if not isinstance(endings, dict) or not endings:
        raise ValueError(f"missing endings in {catalog}")
    paths = {
        "THIRD_PARTY_NOTICES.txt",
        "assets/fonts/OFL-NotoSansJP.txt",
        "assets/fonts/x12y16pxMaruMonica_LICENSE.txt",
        "assets/audio/se/SOURCE.md",
    }
    for ending_id, info in endings.items():
        ref = info.get("text_file") if isinstance(info, dict) else None
        if not isinstance(ref, str) or not ref.startswith("res://docs/") or ".." in Path(ref).parts:
            raise ValueError(f"invalid text_file for {ending_id} in {catalog}")
        paths.add(ref.removeprefix("res://"))
    for name in sorted(paths):
        text = (root / name).read_bytes()
        if not text.decode("utf-8-sig").strip():
            raise ValueError(f"empty release text: {name}")
        texts[name] = text
    return texts


def web_images(root: Path) -> dict[str, bytes]:
    paths = set((root / "assets_web").rglob("*.webp"))
    original = root / "assets/images"
    for source in original.rglob("*.png"):
        relative = source.relative_to(original)
        if relative.parts[0] != "character":
            paths.add(root / "assets_web/images" / relative.with_suffix(".webp"))
    if not paths:
        raise ValueError("no Web images found")
    images = {}
    for path in sorted(paths):
        data = path.read_bytes()
        if (data[:4] != b"RIFF" or data[8:12] != b"WEBP"
                or data[12:16] not in (b"VP8 ", b"VP8L", b"VP8X")
                or int.from_bytes(data[4:8], "little") + 8 != len(data)):
            raise ValueError(f"invalid WebP file: {path}")
        images[path.relative_to(root).as_posix()] = data
    return images


def entries(path: Path, expected: dict[str, bytes] | None = None):
    pending = set(expected or {})
    with path.open("rb") as handle:
        pack_start = 0
        if read_exact(handle, 4) != PCK_MAGIC:
            handle.seek(-12, 2)
            embedded_size, footer_magic = struct.unpack("<Q4s", read_exact(handle, 12))
            if footer_magic != PCK_MAGIC:
                raise ValueError("not a Godot PCK or executable with an embedded PCK")
            pack_start = path.stat().st_size - 12 - embedded_size
            if pack_start <= 0:
                raise ValueError("invalid embedded PCK size")
            handle.seek(pack_start)
            if read_exact(handle, 4) != PCK_MAGIC:
                raise ValueError("embedded PCK header was not found")
        pack_format = read_u32(handle)
        if pack_format != 3:
            raise ValueError(f"unsupported Godot PCK format: {pack_format}")
        read_exact(handle, 12)  # engine version
        pack_flags = read_u32(handle)
        file_base = read_u64(handle)
        if pack_flags & PACK_REL_FILEBASE:
            file_base += pack_start
        directory_offset = read_u64(handle)
        if directory_offset <= 0 or directory_offset >= path.stat().st_size:
            raise ValueError("invalid PCK directory offset")
        handle.seek(pack_start + directory_offset)
        file_count = read_u32(handle)
        for _ in range(file_count):
            path_size = read_u32(handle)
            if path_size <= 0 or path_size > MAX_PATH_BYTES:
                raise ValueError(f"invalid PCK path size: {path_size}")
            packed_path = read_exact(handle, path_size).rstrip(b"\0").decode("utf-8")
            offset = read_u64(handle)
            size = read_u64(handle)
            read_exact(handle, 16)  # MD5 digest
            flags = read_u32(handle)
            if expected and packed_path in expected:
                kind = "image" if packed_path.endswith(".webp") else "text"
                if flags:
                    raise ValueError(f"release {kind} must be a regular packed file: {packed_path}")
                if packed_path not in pending:
                    raise ValueError(f"duplicate packed {kind}: {packed_path}")
                pending.remove(packed_path)
                source = expected[packed_path]
                next_entry = handle.tell()
                handle.seek(file_base + offset)
                if size != len(source) or read_exact(handle, size) != source:
                    raise ValueError(f"packed {kind} differs from source: {packed_path}")
                handle.seek(next_entry)
            yield packed_path, size, flags, offset
        if pending:
            name = min(pending)
            kind = "image" if name.endswith(".webp") else "text"
            raise ValueError(f"missing packed {kind}: {name}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pck", type=Path)
    parser.add_argument("--verify-texts", type=Path, metavar="PROJECT", help="compare endings and credits to source")
    parser.add_argument("--verify-web-images", type=Path, metavar="PROJECT", help="compare optimized WebP files to source")
    args = parser.parse_args()
    try:
        expected = release_texts(args.verify_texts) if args.verify_texts else {}
        if args.verify_web_images:
            expected.update(web_images(args.verify_web_images))
        for packed_path, size, flags, _offset in entries(args.pck, expected):
            if args.verify_web_images and packed_path.startswith("assets_web/") and packed_path not in expected:
                raise ValueError(f"unexpected Web asset: {packed_path}")
            print(f"{packed_path}\t{size}\t{flags}")
    except (OSError, UnicodeDecodeError, ValueError) as error:
        parser.error(str(error))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
