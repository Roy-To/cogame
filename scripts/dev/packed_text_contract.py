#!/usr/bin/env python3
"""Exercise the release text audit against small standalone and embedded packs."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import struct
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[2]
AUDIT = ROOT / "scripts/dev/pck_manifest_audit.py"


def pack(files: dict[str, bytes], embedded: bool = False, flagged: str = "") -> bytes:
    data = bytearray()
    directory = bytearray(struct.pack("<I", len(files)))
    for name, content in files.items():
        key = name.encode()
        directory += struct.pack("<I", len(key)) + key
        directory += struct.pack("<QQ16xI", len(data), len(content), 2 if name == flagged else 0)
        data += content
    header = struct.pack("<4sIIIIIQQ72x", b"GDPC", 3, 4, 6, 0, 2, 112, 112 + len(data))
    pck = header + data + directory
    return b"MZ" + pck + struct.pack("<Q4s", len(pck), b"GDPC") if embedded else pck


def run(web_fixture: Path | None) -> None:
    catalog = "data/ending_texts.json"
    ending = "docs/ED_FIXTURE.txt"
    files = {
        catalog: json.dumps({"route": {"text_file": "res://" + ending}}).encode(),
        ending: "白い天井".encode(),
        "THIRD_PARTY_NOTICES.txt": b"notices",
        "assets/fonts/OFL-NotoSansJP.txt": b"Noto",
        "assets/fonts/x12y16pxMaruMonica_LICENSE.txt": b"MaruMonica",
        "assets/audio/se/SOURCE.md": b"SE",
        "data/cards.json": b"[]",
    }
    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp)
        for name, content in files.items():
            (base / name).parent.mkdir(parents=True, exist_ok=True)
            (base / name).write_bytes(content)
        pck = base / "game.pck"

        def check(contents, missing="", embedded=False, flagged=""):
            pck.write_bytes(pack(contents, embedded, flagged))
            result = subprocess.run(
                ["python3", str(AUDIT), str(pck), "--verify-texts", str(base)],
                capture_output=True, text=True,
            )
            if missing:
                assert result.returncode != 0 and missing in result.stderr, result
            else:
                assert result.returncode == 0, result.stderr
                assert f"{ending}\t{len(files[ending])}\t0" in result.stdout.splitlines()

        check(files)
        check(files, embedded=True)
        check(files, ending, flagged=ending)
        check({k: v for k, v in files.items() if k != ending}, ending)
        check({**files, ending: b""}, ending)
        check({**files, ending: b"x" * len(files[ending])}, ending, embedded=True)
        check({**files, catalog: b"{}"}, catalog)
        check({k: v for k, v in files.items() if k != "THIRD_PARTY_NOTICES.txt"}, "THIRD_PARTY_NOTICES.txt")
        (base / ending).write_text("  \n", encoding="utf-8")
        check({**files, ending: b"  \n"}, ending)
    if web_fixture:
        files["assets_web/images/cards/test.webp"] = bytes.fromhex(
            "524946461a000000574542505650384c0d0000002f00000010071011118888fe0700"  # 1px WebP
        )
        for name, content in files.items():
            dest = web_fixture / name
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(content)
        (web_fixture / "build/web/index.pck").write_bytes(pack(files))
        (web_fixture / "missing.pck").write_bytes(pack({k: v for k, v in files.items() if k != ending}))
        (web_fixture / "no-images.pck").write_bytes(pack({k: v for k, v in files.items() if not k.endswith(".webp")}))
    print("Packed text checks: ok")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--web-fixture", type=Path)
    run(parser.parse_args().web_fixture)
