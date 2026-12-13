#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="${COGAME_PROJECT_ROOT:-$(cd "$SCRIPT_DIR/../.." && pwd)}"
WEB_DIR="${COGAME_WEB_DIR:-${ROOT_DIR}/build/web}"
RELEASE_DIR="${COGAME_WEB_RELEASE_DIR:-${ROOT_DIR}/build/releases}"
RELEASE_DATE="${COGAME_RELEASE_DATE:-$(date +%Y%m%d)}"
BUNDLE_PATH="${RELEASE_DIR}/CoGame-Web-trial-${RELEASE_DATE}.zip"
ITCH_PATH="${RELEASE_DIR}/CoGame-Web-trial-${RELEASE_DATE}-itch.zip"
CHECKSUM_PATH="${RELEASE_DIR}/CoGame-Web-trial-${RELEASE_DATE}.sha256"

fail() {
  echo "Web release package failed: $*" >&2
  exit 1
}

for required in index.html index.js index.pck index.wasm index.audio.worklet.js index.audio.position.worklet.js; do
  [[ -s "${WEB_DIR}/${required}" ]] || {
    fail "missing ${WEB_DIR}/${required}"
  }
done

command -v zip >/dev/null 2>&1 || {
  fail "zip is required"
}
command -v python3 >/dev/null 2>&1 || fail "python3 is required"
command -v rg >/dev/null 2>&1 || fail "rg is required"

pck_path="${WEB_DIR}/index.pck"
if [[ -n "${COGAME_WEB_RELEASE_INPUTS:-}" ]]; then
  IFS=':' read -r -a release_inputs <<<"${COGAME_WEB_RELEASE_INPUTS}"
else
  release_inputs=(
    "${ROOT_DIR}/project.godot"
    "${ROOT_DIR}/export_presets.cfg"
    "${ROOT_DIR}/web/shell.html"
    "${ROOT_DIR}/scenes"
    "${ROOT_DIR}/scripts/main.gd"
    "${ROOT_DIR}/scripts/core"
    "${ROOT_DIR}/scripts/ui"
    "${ROOT_DIR}/data"
    "${ROOT_DIR}"/docs/ED_*.txt
    "${ROOT_DIR}/assets/audio"
    "${ROOT_DIR}/assets/fonts"
    "${ROOT_DIR}/assets/icons"
    "${ROOT_DIR}/assets_web"
    "${ROOT_DIR}/THIRD_PARTY_NOTICES.txt"
  )
fi
for release_input in "${release_inputs[@]}"; do
  [[ -e "${release_input}" ]] || continue
  if [[ -f "${release_input}" ]]; then
    [[ ! "${release_input}" -nt "${pck_path}" ]] || fail "stale index.pck; newer input: ${release_input}"
  else
    newer_input="$(find "${release_input}" -type f ! -name '*.import' -newer "${pck_path}" -print -quit)"
    [[ -z "${newer_input}" ]] || fail "stale index.pck; newer input: ${newer_input}"
  fi
done

package_dir="$(mktemp -d)"
trap 'rm -rf "$package_dir"' EXIT
mkdir -p "${package_dir}/web-current"
cp -R "${WEB_DIR}"/. "${package_dir}/web-current/"
if ! python3 "${SCRIPT_DIR}/pck_manifest_audit.py" "${package_dir}/web-current/index.pck" \
    --verify-web-images "$ROOT_DIR" --verify-texts "$ROOT_DIR" >"${package_dir}/manifest.tsv"; then
  fail "index.pck failed the release text or Web image audit"
fi

if [[ -n "${COGAME_WEB_REQUIRED_ASSETS:-}" ]]; then
  IFS=',' read -r -a required_assets <<<"${COGAME_WEB_REQUIRED_ASSETS}"
else
  required_assets=(
    "data/cards.json"
    "assets_web/images/cards/atk_strike.webp"
    "assets_web/generated/pixel_runtime/images/ui/day/home_interactive_pixel_v2.webp"
    "assets_web/generated/pixel_runtime/images/ui/day/hospital_ward_interactive_pixel_v2.webp"
    "assets_web/generated/pixel_runtime/images/ui/night/dream_route_map_pixel_v2.webp"
    "assets_web/generated/title/memory_night_logo.webp"
    "assets_web/generated/title/title_bg_night.webp"
    "assets_web/generated/title/title_bg_hospital.webp"
    "assets_web/generated/title/title_bg_courtyard.webp"
  )
fi
# A supplied manifest can add checks but cannot replace the staged pack.
for manifest_path in "${package_dir}/manifest.tsv" "${COGAME_WEB_MANIFEST_PATH:-}"; do
  [[ -n "$manifest_path" ]] || continue
  for required_asset in "${required_assets[@]}"; do
    awk -F '\t' -v expected="$required_asset" '$1 == expected {found = 1} END {exit(found ? 0 : 1)}' "$manifest_path" \
      || fail "index.pck is missing required asset: ${required_asset}"
  done
  if rg -q '^scripts/dev/' "${manifest_path}"; then
    fail "index.pck contains development-only scripts"
  fi
  if rg -q '^assets/(images|generated)/.*\.(png|webp)(\.import)?\t' "${manifest_path}"; then
    fail "index.pck contains source images instead of Web assets"
  fi
  if rg -q '^\.godot/imported/.*\.webp-.*\.ctex\t' "${manifest_path}"; then
    fail "index.pck contains reimported WebP textures"
  fi
done

mkdir -p "$RELEASE_DIR"
mkdir -p "${package_dir}/web-current/licenses"
cp "${ROOT_DIR}/THIRD_PARTY_NOTICES.txt" "${package_dir}/web-current/"
cp "${ROOT_DIR}/assets/fonts/OFL-NotoSansJP.txt" "${ROOT_DIR}/assets/fonts/x12y16pxMaruMonica_LICENSE.txt" "${package_dir}/web-current/licenses/"

rm -f "$BUNDLE_PATH" "$ITCH_PATH" "$CHECKSUM_PATH"
(
  cd "$package_dir"
  zip -q -r "$BUNDLE_PATH" web-current
)
(
  cd "${package_dir}/web-current"
  zip -q -r "$ITCH_PATH" .
)
(
  cd "$RELEASE_DIR"
  shasum -a 256 "$(basename "$BUNDLE_PATH")" "$(basename "$ITCH_PATH")" >"$(basename "$CHECKSUM_PATH")"
)

echo "Web release package: ${BUNDLE_PATH}"
echo "Itch package: ${ITCH_PATH}"
echo "Checksums: ${CHECKSUM_PATH}"
