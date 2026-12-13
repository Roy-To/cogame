#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
OUTPUT_DIR="${COGAME_PIXEL_QA_DIR:-/tmp/cogame_pixel_landscape_qa}"
SLOT="${COGAME_PIXEL_QA_SLOT:-99}"
WIDTH=1280
HEIGHT=720

source "${ROOT_DIR}/scripts/dev/isolated_home.sh"
trap 'rm -rf "${COGAME_TEST_HOME}"' EXIT
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/verify_test_home.gd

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

BATTLE_CASES=(
  turn_danger
  hand1_enemy1
  hand5_enemy3
  hand10_enemy5
  focus
  attack
  damage
  defeat
  status_detail
  pile_overlay
)

REGRESSION_CASES=(
  normal_title
  normal_day
  normal_battle
  portrait_title
  portrait_day
  portrait_battle
)

if [[ ! -x "${GODOT_BIN}" ]]; then
  echo "Godot executable not found: ${GODOT_BIN}" >&2
  exit 1
fi
if ! command -v rg >/dev/null 2>&1; then
  echo "pixel_landscape_qa.sh requires rg (ripgrep)." >&2
  exit 1
fi

mkdir -p "${OUTPUT_DIR}/phases" "${OUTPUT_DIR}/battle" "${OUTPUT_DIR}/regression" "${OUTPUT_DIR}/logs"

validate_image() {
  local image_path="$1"
  local width="$2"
  local height="$3"
  local image_info
  image_info="$(file -b "${image_path}")"
  if [[ "${image_info}" != *"PNG image data, ${width} x ${height}"* ]]; then
    echo "Unexpected screenshot dimensions: ${image_path}" >&2
    echo "${image_info}" >&2
    return 1
  fi
}

validate_log() {
  local log_path="$1"
  if rg -n "ERROR:|SCRIPT ERROR:|Parse Error:|Invalid call\.|Could not save UI screenshot|LAYOUT_QA:|ObjectDB instances leaked|resources still in use|RID allocations leaked" "${log_path}" >/dev/null; then
    cat "${log_path}" >&2
    return 1
  fi
}

capture() {
  local group="$1"
  local name="$2"
  local phase="$3"
  shift 3

  local image_path="${OUTPUT_DIR}/${group}/${name}.png"
  local log_path="${OUTPUT_DIR}/logs/${group}_${name}.log"
  local auto_config=0
  if [[ "${phase}" == "config" ]]; then
    auto_config=1
  fi

  echo "Capture ${group}/${name}"
  if ! env \
    COGAME_PIXEL_ART_PROTOTYPE=1 \
    COGAME_AUTO_LOAD_SLOT="${SLOT}" \
    COGAME_AUTO_PHASE="${phase}" \
    COGAME_AUTO_CONFIG="${auto_config}" \
    COGAME_DEBUG_DEFAULT_ON=0 \
    COGAME_CAPTURE_WIDTH="${WIDTH}" \
    COGAME_CAPTURE_HEIGHT="${HEIGHT}" \
    COGAME_CAPTURE_PATH="${image_path}" \
    COGAME_CAPTURE_FRESH_SLOT=1 \
    COGAME_CAPTURE_DELETE_SLOT=1 \
    COGAME_CAPTURE_ASSERT_LAYOUT=1 \
    "$@" \
    "${GODOT_BIN}" --path "${ROOT_DIR}" --resolution "${WIDTH}x${HEIGHT}" \
      --script res://scripts/dev/ui_screenshot.gd >"${log_path}" 2>&1; then
    cat "${log_path}" >&2
    return 1
  fi

  validate_log "${log_path}"
  if [[ ! -s "${image_path}" ]]; then
    echo "Screenshot was not created: ${image_path}" >&2
    cat "${log_path}" >&2
    return 1
  fi
  validate_image "${image_path}" "${WIDTH}" "${HEIGHT}"
}

regression_capture() {
  local name="$1"
  local phase="$2"
  local width="$3"
  local height="$4"
  local image_path="${OUTPUT_DIR}/regression/${name}.png"
  local log_path="${OUTPUT_DIR}/logs/regression_${name}.log"

  echo "Regression ${name}"
  if ! env \
    COGAME_PIXEL_ART_PROTOTYPE=0 \
    COGAME_AUTO_LOAD_SLOT="${SLOT}" \
    COGAME_AUTO_PHASE="${phase}" \
    COGAME_AUTO_CONFIG=0 \
    COGAME_DEBUG_DEFAULT_ON=0 \
    COGAME_CAPTURE_WIDTH="${width}" \
    COGAME_CAPTURE_HEIGHT="${height}" \
    COGAME_CAPTURE_PATH="${image_path}" \
    COGAME_CAPTURE_FRESH_SLOT=1 \
    COGAME_CAPTURE_DELETE_SLOT=1 \
    COGAME_CAPTURE_ASSERT_LAYOUT=1 \
    "${GODOT_BIN}" --path "${ROOT_DIR}" --resolution "${width}x${height}" \
      --script res://scripts/dev/ui_screenshot.gd >"${log_path}" 2>&1; then
    cat "${log_path}" >&2
    return 1
  fi
  validate_log "${log_path}"
  if [[ ! -s "${image_path}" ]]; then
    echo "Screenshot was not created: ${image_path}" >&2
    cat "${log_path}" >&2
    return 1
  fi
  validate_image "${image_path}" "${width}" "${height}"
}

script_check() {
  local name="$1"
  local script_path="$2"
  shift 2
  local log_path="${OUTPUT_DIR}/logs/check_${name}.log"
  echo "Check ${name}"
  if ! env COGAME_AUTO_LOAD_SLOT="${SLOT}" COGAME_AUTO_PHASE=battle COGAME_DEBUG_DEFAULT_ON=0 "$@" \
    "${GODOT_BIN}" --path "${ROOT_DIR}" --script "${script_path}" >"${log_path}" 2>&1; then
    cat "${log_path}" >&2
    return 1
  fi
  validate_log "${log_path}"
}

journey_check() {
  local name="$1"
  shift
  local log_path="${OUTPUT_DIR}/logs/check_${name}.log"
  echo "Check ${name}"
  if ! env COGAME_JOURNEY_SLOT=98 COGAME_DEBUG_DEFAULT_ON=0 "$@" \
    "${GODOT_BIN}" --path "${ROOT_DIR}" --script res://scripts/dev/release_journey_check.gd >"${log_path}" 2>&1; then
    cat "${log_path}" >&2
    return 1
  fi
  validate_log "${log_path}"
  if ! rg -q "RELEASE_JOURNEY_OK" "${log_path}"; then
    cat "${log_path}" >&2
    return 1
  fi
}

for phase in "${PHASES[@]}"; do
  capture phases "${phase}" "${phase}"
done

capture phases history_config day COGAME_CAPTURE_HISTORY_SAMPLE=1
capture phases history_ended ended COGAME_CAPTURE_HISTORY_SAMPLE=1
capture phases backflow_14 day COGAME_CAPTURE_BACKFLOW_TOTAL=14
capture phases backflow_15 battle COGAME_CAPTURE_BACKFLOW_TOTAL=15

capture battle turn_danger battle COGAME_CAPTURE_TURN_DANGER=1
capture battle hand1_enemy1 battle \
  COGAME_CAPTURE_HAND_SIZE=1 COGAME_CAPTURE_ENEMY_COUNT=1
capture battle hand5_enemy3 battle \
  COGAME_CAPTURE_HAND_SIZE=5 COGAME_CAPTURE_ENEMY_COUNT=3
capture battle hand10_enemy5 battle \
  COGAME_CAPTURE_HAND_SIZE=10 COGAME_CAPTURE_ENEMY_COUNT=5
capture battle focus battle \
  COGAME_CAPTURE_HAND_SIZE=5 COGAME_CAPTURE_ENEMY_COUNT=3 \
  COGAME_CAPTURE_CARD_FOCUS_INDEX=2
capture battle attack battle \
  COGAME_CAPTURE_HAND_SIZE=5 COGAME_CAPTURE_ENEMY_COUNT=3 \
  COGAME_CAPTURE_ENEMY_ATTACK_SEQUENCE=impact
capture battle damage battle \
  COGAME_CAPTURE_HAND_SIZE=5 COGAME_CAPTURE_ENEMY_COUNT=3 \
  COGAME_CAPTURE_DAMAGE_FLASH=enemy
capture battle defeat battle \
  COGAME_CAPTURE_HAND_SIZE=5 COGAME_CAPTURE_ENEMY_COUNT=3 \
  COGAME_CAPTURE_DEFEAT_EFFECT=common
capture battle status_detail battle \
  COGAME_CAPTURE_HAND_SIZE=5 COGAME_CAPTURE_ENEMY_COUNT=3 \
  COGAME_CAPTURE_STATUS_SAMPLE=1 COGAME_CAPTURE_STATUS_DETAIL=1
capture battle pile_overlay battle \
  COGAME_CAPTURE_HAND_SIZE=5 COGAME_CAPTURE_ENEMY_COUNT=3 \
  COGAME_CAPTURE_PILE_OVERLAY=draw

regression_capture normal_title title 1280 720
regression_capture normal_day day 1280 720
regression_capture normal_battle battle 1280 720
regression_capture portrait_title title 540 900
regression_capture portrait_day day 540 900
regression_capture portrait_battle battle 540 900

mkdir -p "${OUTPUT_DIR}/previews"
script_check desktop_hand res://scripts/dev/desktop_hand_check.gd \
  COGAME_PIXEL_ART_PROTOTYPE=0 COGAME_DESKTOP_HAND_DIR="${OUTPUT_DIR}/previews"
script_check desktop_focus res://scripts/dev/desktop_focus_check.gd \
  COGAME_PIXEL_ART_PROTOTYPE=0 COGAME_DESKTOP_FOCUS_DIR="${OUTPUT_DIR}/previews"
for pixel in 0 1; do
  for menu_check in menu_navigation portrait_title portrait_config; do
    (
      # Each title flow creates and resumes the default slot in a clean profile.
      source "${ROOT_DIR}/scripts/dev/isolated_home.sh"
      trap 'rm -rf "${COGAME_TEST_HOME}"' EXIT
      script_check "${menu_check}_${pixel}" "res://scripts/dev/${menu_check}_check.gd" \
        COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_TITLE_QA_DIR="${OUTPUT_DIR}/previews"
    )
  done
  script_check "tutorial_guide_layout_${pixel}" res://scripts/dev/tutorial_guide_layout_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_GUIDE_DIR="${OUTPUT_DIR}/previews"
  script_check "portrait_progress_${pixel}" res://scripts/dev/portrait_progress_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=day
  script_check "portrait_landmarks_${pixel}" res://scripts/dev/portrait_landmarks_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=day COGAME_OPTIONS_DIR="${OUTPUT_DIR}/previews"
  script_check "event_forecast_${pixel}" res://scripts/dev/event_forecast_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=day COGAME_EVENT_FORECAST_DIR="${OUTPUT_DIR}/previews"
  script_check "deck_navigation_${pixel}" res://scripts/dev/deck_navigation_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=card_reward COGAME_DECK_NAV_DIR="${OUTPUT_DIR}/previews"
  script_check "deck_preview_layout_${pixel}" res://scripts/dev/deck_preview_layout_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=card_reward COGAME_DECK_PREVIEW_DIR="${OUTPUT_DIR}/previews"
  script_check "portrait_reward_${pixel}" res://scripts/dev/portrait_reward_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=card_reward COGAME_ENEMY_QA_DIR="${OUTPUT_DIR}/previews"
  script_check "portrait_deck_${pixel}" res://scripts/dev/portrait_deck_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=card_reward COGAME_ENEMY_QA_DIR="${OUTPUT_DIR}/previews"
  script_check "rest_preview_${pixel}" res://scripts/dev/rest_preview_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=rest COGAME_REST_PREVIEW_DIR="${OUTPUT_DIR}/previews"
  script_check "relic_preview_${pixel}" res://scripts/dev/relic_preview_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=relic_reward COGAME_RELIC_PREVIEW_DIR="${OUTPUT_DIR}/previews"
  script_check "portrait_options_${pixel}" res://scripts/dev/portrait_options_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=rest COGAME_OPTIONS_DIR="${OUTPUT_DIR}/previews"
  script_check "story_controls_${pixel}" res://scripts/dev/story_controls_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=day
  script_check "browser_landscape_${pixel}" res://scripts/dev/browser_landscape_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=day COGAME_STORY_QA_DIR="${OUTPUT_DIR}/previews"
  script_check "portrait_story_${pixel}" res://scripts/dev/portrait_story_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=day COGAME_STORY_QA_DIR="${OUTPUT_DIR}/previews"
  script_check "shop_preview_${pixel}" res://scripts/dev/shop_preview_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=shop COGAME_SHOP_PREVIEW_DIR="${OUTPUT_DIR}/previews"
  script_check "portrait_shop_${pixel}" res://scripts/dev/portrait_shop_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=shop COGAME_OPTIONS_DIR="${OUTPUT_DIR}/previews"
  script_check "deck_filters_${pixel}" res://scripts/dev/deck_filters_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=day COGAME_DECK_FILTERS_DIR="${OUTPUT_DIR}/previews"
  script_check "memory_preview_${pixel}" res://scripts/dev/memory_preview_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=memory_choice COGAME_MEMORY_PREVIEW_DIR="${OUTPUT_DIR}/previews"
  script_check "reward_fit_${pixel}" res://scripts/dev/reward_fit_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=card_reward COGAME_REWARD_FIT_DIR="${OUTPUT_DIR}/previews"
  script_check "browser_night_map_${pixel}" res://scripts/dev/browser_night_map_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=night_map COGAME_ROUTE_QA_DIR="${OUTPUT_DIR}/previews"
  script_check "night_route_preview_${pixel}" res://scripts/dev/night_route_preview_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_AUTO_PHASE=night_map COGAME_ROUTE_QA_DIR="${OUTPUT_DIR}/previews"
  script_check "card_forecast_${pixel}" res://scripts/dev/card_forecast_ui_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_ENEMY_QA_DIR="${OUTPUT_DIR}/previews"
  script_check "backflow_feedback_${pixel}" res://scripts/dev/backflow_feedback_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_ENEMY_QA_DIR="${OUTPUT_DIR}/previews"
  script_check "card_response_${pixel}" res://scripts/dev/card_response_ui_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_ENEMY_QA_DIR="${OUTPUT_DIR}/previews"
  script_check "portrait_hand_${pixel}" res://scripts/dev/portrait_hand_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel" COGAME_ENEMY_QA_DIR="${OUTPUT_DIR}/previews"
  script_check "turn_forecast_${pixel}" res://scripts/dev/turn_forecast_ui_check.gd \
    COGAME_PIXEL_ART_PROTOTYPE="$pixel"
done

# The portrait focus check runs first. The landscape interaction check resets and
# removes the same reserved QA slot, so no test save is left behind.
script_check portrait_card_focus res://scripts/dev/mobile_battle_card_focus_check.gd \
  COGAME_PIXEL_ART_PROTOTYPE=0
script_check landscape_card_play res://scripts/dev/pixel_landscape_interaction_check.gd \
  COGAME_PIXEL_ART_PROTOTYPE=1
journey_check normal_release_journey COGAME_PIXEL_ART_PROTOTYPE=0
journey_check pixel_release_journey COGAME_PIXEL_ART_PROTOTYPE=1

expected_count=$((${#PHASES[@]} + ${#BATTLE_CASES[@]} + ${#REGRESSION_CASES[@]} + 4))
actual_count=$(find "${OUTPUT_DIR}/phases" "${OUTPUT_DIR}/battle" "${OUTPUT_DIR}/regression" -type f -name '*.png' | wc -l | tr -d ' ')
if [[ "${actual_count}" -ne "${expected_count}" ]]; then
  echo "Expected ${expected_count} screenshots, found ${actual_count}." >&2
  exit 1
fi

echo "Pixel landscape QA: ok (${actual_count} screenshots)"
echo "Output: ${OUTPUT_DIR}"
