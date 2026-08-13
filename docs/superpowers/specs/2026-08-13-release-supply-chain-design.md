# Release Supply-Chain Metadata

## Problem and intended outcome

Web and Windows packages currently have SHA-256 sidecars, but consumers cannot see a machine-readable component inventory or connect an artifact digest to its source revision and CI build. Add deterministic SPDX SBOM generation, a release manifest, unified checksums, and GitHub artifact attestations where the repository plan supports them. Preserve a clear boundary for future Windows Authenticode signing without requiring a certificate now.

## Current behavior and relevant code paths

- `scripts/dev/package_web_release.sh` creates normal and itch ZIP files plus checksums.
- `scripts/dev/windows_release_check.sh` exports and audits the Windows executable; `package_windows_release.sh` packages it but currently relies on macOS `ditto`.
- `.github/workflows/ci.yml` builds and uploads Web and Windows artifacts but does not package Windows, produce an SBOM, or attest artifact provenance.
- The repository is private. GitHub artifact attestations require a public repository on Free/Pro/Team, or Enterprise Cloud for private repositories, so attestation steps must be capability-gated.

## Scope

1. Generate an SPDX 2.3 JSON SBOM for CoGame, Godot, bundled fonts, and the sound-effect collection.
2. Generate a versioned release manifest containing source revision, build identity, artifact sizes/digests, SBOM digest, and Windows signature status.
3. Generate a unified SHA-256 checksum file for the distributable ZIPs and supply-chain metadata.
4. Make the Windows ZIP packager portable to Linux and include it in release CI.
5. Add a PE Authenticode certificate-table probe. Unsigned development builds are reported, while release operators can require a signature through an explicit flag after a certificate is provisioned.
6. Use `actions/attest@v4` for provenance and SPDX SBOM attestations on supported non-PR builds, and always retain unsigned local metadata as CI artifacts.
7. Document local generation and GitHub CLI verification.

## Non-goals

- Do not provision, upload, or handle a code-signing certificate or password.
- Do not sign a Windows executable with a self-signed certificate.
- Do not publish a GitHub Release, itch build, or deployment.
- Do not include Node development dependencies in the shipped-game SBOM because they are build tooling, not runtime components.
- Do not claim SLSA level compliance; the attestation records build provenance but the workflow remains in the application repository.

## Proposed design and alternatives

`generate_release_metadata.py` uses only the Python standard library. It accepts explicit artifact paths, rejects files outside the release directory, hashes them, and writes deterministic JSON when `SOURCE_DATE_EPOCH` and source revision are fixed. SPDX package relationships describe the runtime composition. A separate release manifest records build-specific evidence and refers to the SBOM by digest.

`windows_signature_check.py` reads the PE optional-header security directory without executing the binary. A non-empty certificate table is reported as `certificate-table-present`; absence is `unsigned`. Structural malformed-PE errors fail. This is deliberately not presented as cryptographic signer or timestamp verification; that must be added with Windows `signtool` when credentials are provisioned.

The CI job grants OIDC and attestation permissions only at job scope. Attestation steps run only on non-pull-request builds when repository visibility is public; private repositories without Enterprise support still receive the same SBOM, manifest, and checksums without failing the release audit. This is preferable to silently uploading source metadata to a public Sigstore service from a private project.

## Compatibility and error handling

- Existing package filenames and per-platform checksum files remain valid.
- Metadata generation fails on missing, empty, duplicate, or path-escaping artifacts.
- Artifacts are sorted by filename so output is stable across filesystem ordering.
- The Windows package script uses standard `zip`, already present in the release runner and local development environment.
- Unknown licenses use explicit SPDX `LicenseRef-*` identifiers and explanatory annotations instead of inaccurate standard license claims.

## Verification plan

- Add a contract test using fixture artifacts and synthetic signed/unsigned PE headers.
- Verify deterministic byte-for-byte output under fixed inputs and timestamp.
- Validate every checksum and required SPDX/manifest field.
- Generate metadata from real local Web and Windows packages when available.
- Run shell/YAML syntax checks, `git diff --check`, dependency audit, and the full project suite.
- Push to `main` and confirm fast/full/release CI. On the current private repository, verify the metadata artifact path; attestation execution remains gated until the repository or plan supports it.
