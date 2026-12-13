#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
PRESET_NAME="Windows Desktop"
EXPORT_PATH="${COGAME_WINDOWS_EXPORT_PATH:-${ROOT_DIR}/build/windows/CoGame.exe}"
EXPECTED_PROTOTYPE_COUNT="$(find "${ROOT_DIR}/assets/generated/pixel_prototype" -maxdepth 1 -type f -name '*.png' | wc -l | tr -d ' ')"
EXPECTED_GENERATED_RUNTIME_COUNT="$(jq -r '.logical_path_count' "${ROOT_DIR}/assets/generated/pixel_runtime/pixel_asset_manifest.json")"
EXPECTED_BESPOKE_RUNTIME_COUNT=3
EXPECTED_RUNTIME_COUNT=$((EXPECTED_GENERATED_RUNTIME_COUNT + EXPECTED_BESPOKE_RUNTIME_COUNT))

fail() {
  echo "Windows release check failed: $*" >&2
  exit 1
}

require_file() {
  [[ -s "${ROOT_DIR}/$1" ]] || fail "missing or empty file: $1"
}

require_setting() {
  local file="$1"
  local setting="$2"
  rg -Fq "$setting" "${ROOT_DIR}/${file}" || fail "${file} is missing: ${setting}"
}

manifest_has() {
  local manifest="$1"
  local packed_path="$2"
  awk -F '\t' -v expected="$packed_path" '$1 == expected {found = 1} END {exit(found ? 0 : 1)}' "$manifest"
}

verify_release_manifest() {
  local manifest="$1"
  local label="$2"
  local prototype_count
  local runtime_count
  for packed_path in \
    THIRD_PARTY_NOTICES.txt \
    assets/fonts/OFL-NotoSansJP.txt \
    assets/fonts/x12y16pxMaruMonica_LICENSE.txt \
    assets/audio/se/battle/se_card_attack.mp3.import \
    data/cards.json \
    assets/generated/pixel_prototype/title_background_pixel_v1.png.import \
    assets/generated/pixel_prototype/battle_common_pixel_v1.png.import \
    assets/generated/pixel_runtime/images/backgrounds/day_room.png.import \
    assets/generated/pixel_runtime/images/cards/atk_strike.png.import \
    assets/generated/pixel_runtime/images/ui/day/home_interactive_pixel_v2.png.import \
    assets/generated/pixel_runtime/images/ui/day/hospital_ward_interactive_pixel_v2.png.import \
    assets/generated/pixel_runtime/images/ui/night/dream_route_map_pixel_v2.png.import \
    assets/generated/pixel_runtime/icons/card/card_attack.png.import; do
    manifest_has "$manifest" "$packed_path" || fail "${label} is missing: ${packed_path}"
  done
  prototype_count="$(awk -F '\t' '$1 ~ /^assets\/generated\/pixel_prototype\/.*\.png\.import$/ {count += 1} END {print count + 0}' "$manifest")"
  runtime_count="$(awk -F '\t' '$1 ~ /^assets\/generated\/pixel_runtime\/.*\.png\.import$/ {count += 1} END {print count + 0}' "$manifest")"
  [[ "$prototype_count" -eq "$EXPECTED_PROTOTYPE_COUNT" ]] || fail "${label} has ${prototype_count}/${EXPECTED_PROTOTYPE_COUNT} prototype pixel assets"
  [[ "$runtime_count" -eq "$EXPECTED_RUNTIME_COUNT" ]] || fail "${label} has ${runtime_count}/${EXPECTED_RUNTIME_COUNT} runtime pixel assets"
  if rg -q '^assets/(images|icons)/.*\.png\.import\t' "$manifest"; then
    fail "${label} still contains original high-resolution images"
  fi
  if rg -q '^scripts/dev/' "$manifest"; then
    fail "${label} contains development-only scripts"
  fi
  echo "${label} pixel assets: prototype=${prototype_count}, runtime=${runtime_count}"
}

[[ -x "$GODOT_BIN" ]] || fail "Godot executable not found: ${GODOT_BIN}"
command -v rg >/dev/null 2>&1 || fail "rg is required"

echo "== Windows 1280x720 configuration =="
require_setting project.godot 'window/size/viewport_width=1280'
require_setting project.godot 'window/size/viewport_height=720'
require_setting project.godot 'window/handheld/orientation="landscape"'
require_setting project.godot 'window/stretch/mode="canvas_items"'
require_setting project.godot 'window/stretch/aspect="expand"'
require_setting project.godot 'pixel_art_default_enabled=true'
require_setting export_presets.cfg 'name="Windows Desktop"'
require_setting export_presets.cfg 'platform="Windows Desktop"'
require_setting export_presets.cfg 'custom_features="pixel_art_prototype"'
require_setting export_presets.cfg 'export_path="build/windows/CoGame.exe"'
require_setting export_presets.cfg 'binary_format/embed_pck=true'
require_setting export_presets.cfg 'binary_format/architecture="x86_64"'
require_setting export_presets.cfg 'include_filter="docs/*.txt,assets/fonts/*.txt,assets/generated/pixel_prototype/*.png,assets/audio/se/SOURCE.md,THIRD_PARTY_NOTICES.txt"'
require_setting export_presets.cfg 'exclude_filter="artifacts/*,assets/icons/*,assets/images/*,assets/marketing/*,assets_web/*,assets/generated/pixel_runtime/images/ui/day/hospital_ward_interactive_v1.png,assets/generated/pixel_runtime/images/ui/night/night_route_map_pixel_v1.png,build/*,node_modules/*,outputs/*,scripts/dev/*,tmp/*"'

echo "== Runtime path portability =="
runtime_path_hits="$(
  rg -n '/Users/|/home/|[A-Za-z]:\\\\' \
    "${ROOT_DIR}/project.godot" \
    "${ROOT_DIR}/scenes" \
    "${ROOT_DIR}/scripts/main.gd" \
    "${ROOT_DIR}/scripts/core" \
    "${ROOT_DIR}/scripts/ui" \
    "${ROOT_DIR}/data" || true
)"
if [[ -n "$runtime_path_hits" ]]; then
  echo "$runtime_path_hits" >&2
  fail "host-specific absolute path found in runtime files"
fi
require_setting scripts/core/save_manager.gd 'const SAVE_DIR = "user://saves"'
require_setting scripts/core/settings_manager.gd 'const SETTINGS_PATH = "user://settings.json"'

echo "== Bundled fonts and notices =="
require_file assets/fonts/NotoSansJP-Variable.ttf
require_file assets/fonts/OFL-NotoSansJP.txt
require_file assets/fonts/x12y16pxMaruMonica.ttf
require_file assets/fonts/x12y16pxMaruMonica_LICENSE.txt
require_file THIRD_PARTY_NOTICES.txt
require_setting assets/fonts/OFL-NotoSansJP.txt 'SIL OPEN FONT LICENSE Version 1.1'
require_setting assets/fonts/x12y16pxMaruMonica_LICENSE.txt '.ttfファイルを同梱してのゲームリリースや、商用利用も可能です。'
pixel_asset_count=0
while IFS= read -r pixel_asset; do
  [[ -s "$pixel_asset" ]] || fail "missing or empty pixel asset: ${pixel_asset#"${ROOT_DIR}/"}"
  pixel_asset_count=$((pixel_asset_count + 1))
done < <(find "${ROOT_DIR}/assets/generated/pixel_prototype" -maxdepth 1 -type f -name '*.png' -print | sort)
(( pixel_asset_count > 0 )) || fail "no pixel prototype assets were found"

echo "== Godot import and release-facing checks =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" --editor --quit
for pixel_dir in pixel_prototype pixel_runtime; do
  while IFS= read -r pixel_asset; do
    [[ -s "${pixel_asset}.import" ]] || fail "Godot did not import: ${pixel_asset#"${ROOT_DIR}/"}"
  done < <(find "${ROOT_DIR}/assets/generated/${pixel_dir}" -type f -name '*.png' -print | sort)
done
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/settings_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/data_reference_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/image_asset_reference_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/audio_asset_check.gd

echo "== Export package contents =="
pack_dir="$(mktemp -d)"
trap 'rm -rf "$pack_dir"' EXIT
pack_path="${pack_dir}/CoGame.pck"
"$GODOT_BIN" --headless --path "$ROOT_DIR" --export-pack "$PRESET_NAME" "$pack_path" >/dev/null
[[ -s "$pack_path" ]] || fail "Godot did not create the release PCK"
pack_manifest="${pack_dir}/manifest.tsv"
python3 "${ROOT_DIR}/scripts/dev/pck_manifest_audit.py" "$pack_path" --verify-texts "$ROOT_DIR" >"$pack_manifest"
verify_release_manifest "$pack_manifest" "Release PCK"
pack_bytes="$(wc -c < "$pack_path" | tr -d '[:space:]')"
[[ "$pack_bytes" -le "${COGAME_WINDOWS_MAX_PCK_BYTES:-40000000}" ]] || fail "release PCK is unexpectedly large: ${pack_bytes} bytes"
echo "Release PCK: ${pack_bytes} bytes"

if [[ "${COGAME_WINDOWS_EXPORT:-0}" != "1" ]]; then
  echo "Windows release audit: ok"
  echo "Set COGAME_WINDOWS_EXPORT=1 to build ${EXPORT_PATH}."
  exit 0
fi

echo "== Windows release export =="
godot_version="$("$GODOT_BIN" --version | head -n 1)"
template_version="${godot_version%%.official*}"
if [[ -n "${GODOT_TEMPLATE_DIR:-}" ]]; then
  template_dir="$GODOT_TEMPLATE_DIR"
elif [[ "$(uname -s)" == "Darwin" ]]; then
  template_dir="${HOME}/Library/Application Support/Godot/export_templates/${template_version}"
else
  template_dir="${XDG_DATA_HOME:-${HOME}/.local/share}/godot/export_templates/${template_version}"
fi
for template_name in windows_debug_x86_64.exe windows_release_x86_64.exe; do
  [[ -s "${template_dir}/${template_name}" ]] || fail "missing Godot ${template_version} export template: ${template_dir}/${template_name}"
done
mkdir -p "$(dirname "$EXPORT_PATH")"
"$GODOT_BIN" --headless --path "$ROOT_DIR" --export-release "$PRESET_NAME" "$EXPORT_PATH"
[[ -s "$EXPORT_PATH" ]] || fail "Godot reported success but no executable was produced"
magic="$(od -An -tx1 -N2 "$EXPORT_PATH" | tr -d '[:space:]')"
[[ "$magic" == "4d5a" ]] || fail "exported file does not have a Windows PE MZ header"
export_bytes="$(wc -c < "$EXPORT_PATH" | tr -d '[:space:]')"
[[ "$export_bytes" -le "${COGAME_WINDOWS_MAX_BYTES:-180000000}" ]] || fail "Windows executable is unexpectedly large: ${export_bytes} bytes"
export_manifest="${pack_dir}/windows-exe-manifest.tsv"
python3 "${ROOT_DIR}/scripts/dev/pck_manifest_audit.py" "$EXPORT_PATH" --verify-texts "$ROOT_DIR" >"$export_manifest"
verify_release_manifest "$export_manifest" "Windows executable"
if [[ "${COGAME_WINDOWS_REQUIRE_CERTIFICATE_TABLE:-0}" == "1" ]]; then
  signature_status="$(python3 "${ROOT_DIR}/scripts/dev/windows_signature_check.py" "$EXPORT_PATH" --require-certificate-table)"
else
  signature_status="$(python3 "${ROOT_DIR}/scripts/dev/windows_signature_check.py" "$EXPORT_PATH")"
fi
echo "Windows Authenticode certificate table: ${signature_status}"

licenses_dir="$(dirname "$EXPORT_PATH")/licenses"
mkdir -p "$licenses_dir"
cp "${ROOT_DIR}/THIRD_PARTY_NOTICES.txt" "$(dirname "$EXPORT_PATH")/THIRD_PARTY_NOTICES.txt"
cp "${ROOT_DIR}/assets/fonts/OFL-NotoSansJP.txt" "$licenses_dir/OFL-NotoSansJP.txt"
cp "${ROOT_DIR}/assets/fonts/x12y16pxMaruMonica_LICENSE.txt" "$licenses_dir/x12y16pxMaruMonica_LICENSE.txt"

echo "Windows release export: ok"
echo "Executable: ${EXPORT_PATH}"
echo "Executable size: ${export_bytes} bytes"
echo "Distribute the executable together with THIRD_PARTY_NOTICES.txt and licenses/."
