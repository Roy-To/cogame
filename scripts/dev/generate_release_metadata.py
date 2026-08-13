#!/usr/bin/env python3
"""Generate deterministic SPDX and release-integrity metadata."""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys


SBOM_NAME = "CoGame-SBOM.spdx.json"
MANIFEST_NAME = "CoGame-release-manifest.json"
CHECKSUMS_NAME = "CoGame-release-checksums.sha256"


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def timestamp() -> str:
    raw = os.environ.get("SOURCE_DATE_EPOCH")
    moment = datetime.fromtimestamp(int(raw), timezone.utc) if raw else datetime.now(timezone.utc)
    return moment.replace(microsecond=0).isoformat().replace("+00:00", "Z")


def write_json(path: Path, payload: object) -> None:
    path.write_text(json.dumps(payload, ensure_ascii=False, indent=2, sort_keys=True) + "\n")


def validate_artifacts(release_dir: Path, values: list[Path]) -> list[Path]:
    release_dir = release_dir.resolve()
    artifacts: list[Path] = []
    names: set[str] = set()
    paths: set[Path] = set()
    for value in values:
        artifact = value.resolve()
        if artifact.parent != release_dir:
            raise ValueError(f"artifact must be directly below release directory: {value}")
        if artifact in paths or artifact.name in names:
            raise ValueError(f"duplicate artifact: {artifact.name}")
        if not artifact.is_file() or artifact.stat().st_size == 0:
            raise ValueError(f"artifact is missing or empty: {artifact}")
        artifacts.append(artifact)
        names.add(artifact.name)
        paths.add(artifact)
    if not artifacts:
        raise ValueError("at least one artifact is required")
    return sorted(artifacts, key=lambda item: item.name)


def build_sbom(args: argparse.Namespace, created: str) -> dict:
    revision = args.source_revision or "unknown"
    namespace_repo = args.source_repository.rstrip("/").replace("https://", "")
    packages = [
        {
            "SPDXID": "SPDXRef-Package-CoGame",
            "name": "CoGame",
            "versionInfo": "1.00",
            "downloadLocation": args.source_repository or "NOASSERTION",
            "filesAnalyzed": False,
            "licenseConcluded": "NOASSERTION",
            "licenseDeclared": "NOASSERTION",
            "copyrightText": "NOASSERTION",
            "externalRefs": [{
                "referenceCategory": "PACKAGE-MANAGER",
                "referenceType": "purl",
                "referenceLocator": "pkg:generic/cogame@1.00",
            }],
        },
        {
            "SPDXID": "SPDXRef-Package-Godot",
            "name": "Godot Engine",
            "versionInfo": args.godot_version,
            "downloadLocation": "https://github.com/godotengine/godot",
            "filesAnalyzed": False,
            "licenseConcluded": "MIT",
            "licenseDeclared": "MIT",
            "copyrightText": "Copyright Godot Engine contributors",
            "externalRefs": [{
                "referenceCategory": "PACKAGE-MANAGER",
                "referenceType": "purl",
                "referenceLocator": f"pkg:github/godotengine/godot@{args.godot_version}",
            }],
        },
        {
            "SPDXID": "SPDXRef-Package-NotoSansJP",
            "name": "Noto Sans JP Variable",
            "versionInfo": "NOASSERTION",
            "downloadLocation": "NOASSERTION",
            "filesAnalyzed": False,
            "licenseConcluded": "OFL-1.1",
            "licenseDeclared": "OFL-1.1",
            "copyrightText": "Copyright 2014-2021 Adobe",
        },
        {
            "SPDXID": "SPDXRef-Package-MaruMonica",
            "name": "x12y16pxMaruMonica",
            "versionInfo": "2025-09-03",
            "downloadLocation": "NOASSERTION",
            "filesAnalyzed": False,
            "licenseConcluded": "LicenseRef-MaruMonica",
            "licenseDeclared": "LicenseRef-MaruMonica",
            "copyrightText": "Copyright 2021 hicc",
        },
        {
            "SPDXID": "SPDXRef-Package-SoundEffectLab",
            "name": "Sound Effect Lab sound effects",
            "versionInfo": "2026-07-19",
            "downloadLocation": "https://soundeffect-lab.info/",
            "filesAnalyzed": False,
            "licenseConcluded": "LicenseRef-SoundEffectLab",
            "licenseDeclared": "LicenseRef-SoundEffectLab",
            "copyrightText": "NOASSERTION",
        },
    ]
    relationships = [
        {"spdxElementId": "SPDXRef-DOCUMENT", "relationshipType": "DESCRIBES", "relatedSpdxElement": "SPDXRef-Package-CoGame"},
    ] + [
        {"spdxElementId": "SPDXRef-Package-CoGame", "relationshipType": "DEPENDS_ON", "relatedSpdxElement": item["SPDXID"]}
        for item in packages[1:]
    ]
    return {
        "SPDXID": "SPDXRef-DOCUMENT",
        "spdxVersion": "SPDX-2.3",
        "dataLicense": "CC0-1.0",
        "name": f"CoGame-1.00-{revision[:12]}",
        "documentNamespace": f"https://{namespace_repo}/spdx/cogame-1.00-{revision}",
        "creationInfo": {"created": created, "creators": ["Tool: CoGame release metadata generator"]},
        "documentDescribes": ["SPDXRef-Package-CoGame"],
        "packages": packages,
        "relationships": relationships,
        "hasExtractedLicensingInfos": [
            {
                "licenseId": "LicenseRef-MaruMonica",
                "name": "x12y16pxMaruMonica license",
                "extractedText": "Bundling with games and commercial use are permitted; full Japanese terms ship with the game.",
                "seeAlsos": ["https://hicchicc.github.io/00ff/"],
            },
            {
                "licenseId": "LicenseRef-SoundEffectLab",
                "name": "Sound Effect Lab terms",
                "extractedText": "Commercial game use and modification are permitted; redistribution as a sound library, AI training, and exclusive Content ID registration are prohibited.",
                "seeAlsos": ["https://soundeffect-lab.info/agreement/"],
            },
        ],
    }


def signature_status(path: Path | None) -> str:
    if path is None:
        return "not-applicable"
    checker = Path(__file__).with_name("windows_signature_check.py")
    result = subprocess.run([sys.executable, str(checker), str(path)], check=True, capture_output=True, text=True)
    return result.stdout.strip()


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--release-dir", required=True, type=Path)
    parser.add_argument("--artifact", action="append", required=True, type=Path)
    parser.add_argument("--source-repository", default="NOASSERTION")
    parser.add_argument("--source-revision", default="unknown")
    parser.add_argument("--build-id", default="local")
    parser.add_argument("--godot-version", default="4.6.stable")
    parser.add_argument("--windows-executable", type=Path)
    args = parser.parse_args()
    try:
        args.release_dir.mkdir(parents=True, exist_ok=True)
        artifacts = validate_artifacts(args.release_dir, args.artifact)
        created = timestamp()
        sbom_path = args.release_dir / SBOM_NAME
        manifest_path = args.release_dir / MANIFEST_NAME
        checksums_path = args.release_dir / CHECKSUMS_NAME
        write_json(sbom_path, build_sbom(args, created))
        manifest = {
            "version": 1,
            "created": created,
            "source": {"repository": args.source_repository, "revision": args.source_revision},
            "build": {"id": args.build_id, "godot_version": args.godot_version},
            "windows": {"authenticode_certificate_table": signature_status(args.windows_executable)},
            "artifacts": [
                {"name": item.name, "size": item.stat().st_size, "sha256": sha256(item)} for item in artifacts
            ],
            "sbom": {"name": SBOM_NAME, "sha256": sha256(sbom_path)},
        }
        write_json(manifest_path, manifest)
        checksum_inputs = artifacts + [sbom_path, manifest_path]
        checksums_path.write_text("".join(f"{sha256(item)}  {item.name}\n" for item in checksum_inputs))
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print(f"Release metadata generation failed: {error}", file=sys.stderr)
        return 1
    print(f"Release SBOM: {sbom_path}")
    print(f"Release manifest: {manifest_path}")
    print(f"Release checksums: {checksums_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
