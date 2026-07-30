#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WEB_DIR="${ROOT_DIR}/build/web"
RELEASE_DIR="${ROOT_DIR}/build/releases"
RELEASE_DATE="${COGAME_RELEASE_DATE:-$(date +%Y%m%d)}"
BUNDLE_PATH="${RELEASE_DIR}/CoGame-Web-trial-${RELEASE_DATE}.zip"
ITCH_PATH="${RELEASE_DIR}/CoGame-Web-trial-${RELEASE_DATE}-itch.zip"
CHECKSUM_PATH="${RELEASE_DIR}/CoGame-Web-trial-${RELEASE_DATE}.sha256"

for required in index.html index.js index.pck index.wasm; do
  [[ -s "${WEB_DIR}/${required}" ]] || {
    echo "Web release package failed: missing ${WEB_DIR}/${required}" >&2
    exit 1
  }
done

command -v zip >/dev/null 2>&1 || {
  echo "Web release package failed: zip is required" >&2
  exit 1
}

mkdir -p "$RELEASE_DIR"
package_dir="$(mktemp -d)"
trap 'rm -rf "$package_dir"' EXIT
mkdir -p "${package_dir}/web-current"
cp "${WEB_DIR}"/* "${package_dir}/web-current/"

rm -f "$BUNDLE_PATH" "$ITCH_PATH" "$CHECKSUM_PATH"
(
  cd "$package_dir"
  zip -q -r "$BUNDLE_PATH" web-current
)
(
  cd "$WEB_DIR"
  zip -q -r "$ITCH_PATH" .
)
(
  cd "$RELEASE_DIR"
  shasum -a 256 "$(basename "$BUNDLE_PATH")" "$(basename "$ITCH_PATH")" >"$(basename "$CHECKSUM_PATH")"
)

echo "Web release package: ${BUNDLE_PATH}"
echo "Itch package: ${ITCH_PATH}"
echo "Checksums: ${CHECKSUM_PATH}"
