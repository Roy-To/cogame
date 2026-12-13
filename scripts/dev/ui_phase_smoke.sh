#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SLOT="${COGAME_UI_SLOT:-99}"
source "${ROOT_DIR}/scripts/dev/isolated_home.sh"
trap 'rm -rf "${COGAME_TEST_HOME}"' EXIT
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/verify_test_home.gd

CAPTURE_DIR="$COGAME_TEST_HOME"
PHASES=(
  title
  run_mode
  config
  day
  event_day
  event_night
  night_map
  rest
  battle
  card_reward
  relic_reward
  shop
  memory_choice
  final_choice
  ended
)

for phase in "${PHASES[@]}"; do
  log_file="/tmp/cogame_ui_${phase}.log"
  echo "UI phase: ${phase}"
  auto_config=0
  if [[ "${phase}" == "config" ]]; then
    auto_config=1
  fi
  COGAME_AUTO_LOAD_SLOT="${SLOT}" COGAME_AUTO_PHASE="${phase}" COGAME_AUTO_CONFIG="${auto_config}" COGAME_DEBUG_DEFAULT_ON=0 \
    COGAME_CAPTURE_WIDTH=1280 COGAME_CAPTURE_HEIGHT=720 \
    COGAME_CAPTURE_PATH="${CAPTURE_DIR}/${phase}.png" \
    COGAME_CAPTURE_FRESH_SLOT=1 COGAME_CAPTURE_DELETE_SLOT=1 COGAME_CAPTURE_ASSERT_LAYOUT=0 \
    "${GODOT_BIN}" --path "${ROOT_DIR}" --resolution 1280x720 \
      --script res://scripts/dev/ui_screenshot.gd >"${log_file}" 2>&1
  if rg -q "ERROR:|ObjectDB instances leaked|resources still in use|RID allocations leaked" "${log_file}"; then
    cat "${log_file}"
    exit 1
  fi
  if [[ ! -s "${CAPTURE_DIR}/${phase}.png" ]]; then
    cat "${log_file}"
    echo "UI phase screenshot was not created: ${phase}" >&2
    exit 1
  fi
done

echo "UI phase smoke checks: ok"
