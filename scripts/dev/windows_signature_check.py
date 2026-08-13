#!/usr/bin/env python3
"""Report whether a Windows PE contains an Authenticode certificate table."""

import argparse
from pathlib import Path
import struct
import sys


def certificate_table(path: Path) -> tuple[int, int]:
    data = path.read_bytes()
    if len(data) < 0x40 or data[:2] != b"MZ":
        raise ValueError("not a DOS MZ executable")
    pe_offset = struct.unpack_from("<I", data, 0x3C)[0]
    if pe_offset + 24 > len(data) or data[pe_offset:pe_offset + 4] != b"PE\0\0":
        raise ValueError("missing PE signature")
    optional_offset = pe_offset + 24
    magic = struct.unpack_from("<H", data, optional_offset)[0]
    if magic == 0x10B:
        data_directories_offset = optional_offset + 96
    elif magic == 0x20B:
        data_directories_offset = optional_offset + 112
    else:
        raise ValueError(f"unsupported PE optional-header magic: 0x{magic:04x}")
    security_entry = data_directories_offset + (4 * 8)
    if security_entry + 8 > len(data):
        raise ValueError("truncated PE security directory")
    file_offset, size = struct.unpack_from("<II", data, security_entry)
    if file_offset == 0 and size == 0:
        return 0, 0
    if file_offset == 0 or size < 8 or file_offset + size > len(data):
        raise ValueError("invalid PE certificate table bounds")
    return file_offset, size


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("executable", type=Path)
    parser.add_argument(
        "--require-certificate-table",
        action="store_true",
        help="fail when no Authenticode certificate table is present",
    )
    args = parser.parse_args()
    try:
        offset, size = certificate_table(args.executable)
    except (OSError, ValueError) as error:
        print(f"Windows signature check failed: {error}", file=sys.stderr)
        return 2
    status = "certificate-table-present" if offset and size else "unsigned"
    print(status)
    if args.require_certificate_table and status == "unsigned":
        print("Windows signature check failed: executable is unsigned", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
