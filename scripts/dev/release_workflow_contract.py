#!/usr/bin/env python3
"""Offline contract for tagged release publication safety."""

from __future__ import annotations

import subprocess
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
VALIDATOR = ROOT / "scripts/dev/validate_release_ref.sh"
WORKFLOW = ROOT / ".github/workflows/release.yml"


def validate(version: str, expected_ok: bool, expected_output: str = "") -> None:
    result = subprocess.run(
        ["bash", str(VALIDATOR), version],
        cwd=ROOT,
        text=True,
        capture_output=True,
        check=False,
    )
    assert (result.returncode == 0) is expected_ok, (version, result.stderr)
    if expected_ok:
        assert result.stdout.strip() == expected_output


def require(text: str, fragment: str) -> None:
    assert fragment in text, f"release workflow is missing: {fragment}"


def main() -> None:
    for version, normalized in [("v0.1.0", "0.1.0"), ("v1.0.0", "1.0.0"), ("v12.34.56", "12.34.56")]:
        validate(version, True, normalized)
    for version in ["", "1.2.3", "v1.2", "v1.2.3-rc.1", "v01.2.3", "v1.02.3", "v1.2.03", "v1.2.3.4"]:
        validate(version, False)

    text = WORKFLOW.read_text(encoding="utf-8")
    for fragment in [
        "tags: [\"v*.*.*\"]",
        "workflow_dispatch:",
        "contents: write",
        "id-token: write",
        "attestations: write",
        "validate_release_ref.sh",
        "merge-base --is-ancestor",
        "github.event_name == 'push'",
        "gh release create",
        "--verify-tag",
        "set -o pipefail",
        "CoGame-SBOM.spdx.json",
        "CoGame-release-manifest.json",
        "CoGame-release-checksums.sha256",
    ]:
        require(text, fragment)
    assert "pull_request:" not in text
    publish_section = text.split("- name: Publish GitHub Release", 1)[1]
    assert "if: github.event_name == 'push'" in publish_section
    print("RELEASE_WORKFLOW_CONTRACT_OK")


if __name__ == "__main__":
    main()
