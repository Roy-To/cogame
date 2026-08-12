#!/usr/bin/env python3
"""Print the embedded file table of a Godot 4 PCK as path<TAB>size<TAB>flags."""

from __future__ import annotations

import argparse
import signal
import struct
from pathlib import Path


PCK_MAGIC = b"GDPC"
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


def entries(path: Path):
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
        read_exact(handle, 16)  # engine version and flags
        read_u64(handle)  # file base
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
            yield packed_path, size, flags, offset


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pck", type=Path)
    args = parser.parse_args()
    try:
        for packed_path, size, flags, _offset in entries(args.pck):
            print(f"{packed_path}\t{size}\t{flags}")
    except (OSError, UnicodeDecodeError, ValueError) as error:
        parser.error(str(error))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
