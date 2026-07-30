#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SLOT="${COGAME_UI_SLOT:-1}"
PHASES=(
  title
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
    "${GODOT_BIN}" --path "${ROOT_DIR}" --quit-after 1 >"${log_file}" 2>&1
  if rg -q "ERROR:" "${log_file}"; then
    cat "${log_file}"
    exit 1
  fi
done

echo "UI phase smoke checks: ok"
