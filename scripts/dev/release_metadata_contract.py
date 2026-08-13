#!/usr/bin/env python3
import hashlib
import json
import os
from pathlib import Path
import struct
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[2]
GENERATOR = ROOT / "scripts/dev/generate_release_metadata.py"
SIGNATURE_CHECK = ROOT / "scripts/dev/windows_signature_check.py"


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def synthetic_pe(path: Path, signed: bool) -> None:
    payload = bytearray(512)
    payload[0:2] = b"MZ"
    struct.pack_into("<I", payload, 0x3C, 0x80)
    payload[0x80:0x84] = b"PE\0\0"
    struct.pack_into("<H", payload, 0x98, 0x20B)
    if signed:
        struct.pack_into("<II", payload, 0x128, 400, 32)
    path.write_bytes(payload)


def run() -> None:
    with tempfile.TemporaryDirectory(prefix="cogame-release-metadata-") as tmp:
        base = Path(tmp)
        release = base / "releases"
        release.mkdir()
        web = release / "CoGame-Web.zip"
        windows = release / "CoGame-Windows.zip"
        web.write_bytes(b"web fixture\n")
        windows.write_bytes(b"windows fixture\n")
        unsigned_pe = base / "unsigned.exe"
        signed_pe = base / "signed.exe"
        synthetic_pe(unsigned_pe, False)
        synthetic_pe(signed_pe, True)

        unsigned = subprocess.run(
            ["python3", str(SIGNATURE_CHECK), str(unsigned_pe)],
            check=True, capture_output=True, text=True,
        )
        assert unsigned.stdout.strip() == "unsigned"
        signed = subprocess.run(
            ["python3", str(SIGNATURE_CHECK), str(signed_pe), "--require-certificate-table"],
            check=True, capture_output=True, text=True,
        )
        assert signed.stdout.strip() == "certificate-table-present"
        rejected = subprocess.run(
            ["python3", str(SIGNATURE_CHECK), str(unsigned_pe), "--require-certificate-table"],
            capture_output=True, text=True,
        )
        assert rejected.returncode != 0

        env = {**os.environ, "SOURCE_DATE_EPOCH": "1786579200"}
        command = [
            "python3", str(GENERATOR),
            "--release-dir", str(release),
            "--artifact", str(web),
            "--artifact", str(windows),
            "--source-repository", "https://github.com/example/cogame",
            "--source-revision", "0123456789abcdef",
            "--build-id", "fixture-42",
            "--godot-version", "4.6.stable",
            "--windows-executable", str(unsigned_pe),
        ]
        subprocess.run(command, env=env, check=True)
        sbom_path = release / "CoGame-SBOM.spdx.json"
        manifest_path = release / "CoGame-release-manifest.json"
        checksums_path = release / "CoGame-release-checksums.sha256"
        first = {path.name: path.read_bytes() for path in (sbom_path, manifest_path, checksums_path)}
        subprocess.run(command, env=env, check=True)
        second = {path.name: path.read_bytes() for path in (sbom_path, manifest_path, checksums_path)}
        assert first == second

        sbom = json.loads(sbom_path.read_text())
        assert sbom["spdxVersion"] == "SPDX-2.3"
        assert sbom["documentDescribes"] == ["SPDXRef-Package-CoGame"]
        package_ids = {item["SPDXID"] for item in sbom["packages"]}
        assert {"SPDXRef-Package-CoGame", "SPDXRef-Package-Godot", "SPDXRef-Package-SoundEffectLab"} <= package_ids

        manifest = json.loads(manifest_path.read_text())
        assert manifest["version"] == 1
        assert manifest["source"]["revision"] == "0123456789abcdef"
        assert manifest["windows"]["authenticode_certificate_table"] == "unsigned"
        assert [item["name"] for item in manifest["artifacts"]] == [web.name, windows.name]
        assert manifest["sbom"]["sha256"] == sha256(sbom_path)

        checksum_rows = checksums_path.read_text().splitlines()
        assert len(checksum_rows) == 4
        for row in checksum_rows:
            digest, filename = row.split("  ", 1)
            assert digest == sha256(release / filename)

        outside = base / "outside.zip"
        outside.write_bytes(b"outside\n")
        escaped = subprocess.run(
            command[:4] + ["--artifact", str(outside)] + command[6:],
            env=env, capture_output=True, text=True,
        )
        assert escaped.returncode != 0

    print("RELEASE_METADATA_CONTRACT_OK")


if __name__ == "__main__":
    run()
