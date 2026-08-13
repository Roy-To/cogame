# Tagged release automation

## Problem and outcome

CI can build and audit Web and Windows packages, but publishing still requires a person to download artifacts and assemble a GitHub Release. A version tag should reproducibly create the same audited packages and publish them with their integrity metadata.

## Current behavior

`.github/workflows/ci.yml` builds both Web packages and the Windows package, then generates an SPDX 2.3 SBOM, a source/build manifest, and unified SHA-256 checksums. It uploads short-lived Actions artifacts but does not create a durable release. Package names use a date for Web and a fixed name for Windows.

## Scope

- Add a dedicated workflow for `vMAJOR.MINOR.PATCH` tags.
- Allow `workflow_dispatch` to exercise the complete build without publishing.
- Reject malformed versions and tagged commits that are not in `origin/main`.
- Use the version in distributable filenames.
- Publish the packages, SBOM, manifest, and checksums through `gh release create`.
- Keep GitHub artifact attestations conditional on repository support.
- Add an offline contract test for version/ref validation and workflow safety properties.

## Non-goals

- Do not create or push a tag in this change.
- Do not publish a GitHub Release while validating this change.
- Do not implement Authenticode signing before signing material is available.
- Do not introduce a changelog generator or a release approval environment yet.

## Design

The release workflow has read-only default permissions and grants `contents: write`, `id-token: write`, and `attestations: write` only to the release job. A push tag is the sole publication path. Manual dispatch requires a version input, runs the identical export/audit/metadata path, and skips the publication step.

The workflow resolves the version from the tag or dispatch input, validates strict SemVer without prerelease/build suffixes, fetches `main`, and verifies that the selected commit is an ancestor of `origin/main`. It sets the existing package scripts' environment overrides so package filenames contain the release version. Publication uses the preinstalled authenticated GitHub CLI with `--verify-tag`; generated release notes are used, with a short note that the Windows executable is unsigned until Authenticode signing is configured.

An offline Python contract executes the ref validator against accepted and rejected inputs and inspects the workflow for the required triggers, permissions, ancestry gate, dry-run publication guard, metadata files, and fail-fast shell behavior.

## Compatibility and errors

Normal branch and pull-request CI remain unchanged. Existing package scripts retain their defaults for local use. Invalid versions, non-main commits, missing packages, checksum failures, or export failures stop the release before publication. Re-running an already-published tag fails instead of mutating that release implicitly.

## Verification

- Run the offline release workflow contract.
- Parse the workflow YAML and run shell syntax checks.
- Run existing release metadata and packaging contracts.
- Push only the workflow implementation to `main` and confirm normal CI remains green.
- Do not create a tag; the first actual version remains an explicit maintainer action.
