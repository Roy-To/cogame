#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SEEDS="${COGAME_CHECK_SEEDS:-101 202 303 404 505}"
SLOT="${COGAME_CHECK_SLOT:-80}"
SPEC_SLOT_BASE="${COGAME_CHECK_SPEC_SLOT_BASE:-80}"

if [[ ! -x "$GODOT_BIN" ]]; then
  echo "Godot executable not found: $GODOT_BIN" >&2
  echo "Set GODOT_BIN=/path/to/Godot to override." >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required for JSON validation." >&2
  exit 1
fi

source "${ROOT_DIR}/scripts/dev/isolated_home.sh"
trap 'rm -rf "${COGAME_TEST_HOME}"' EXIT
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/verify_test_home.gd

echo "== Godot asset import =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" --editor --quit

echo "== Save failure, recovery and tutorial confirmation =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/save_ui_check.gd

echo "== Player slot protection =="
for slot in 1 0 100 abc; do
  guard_log="$COGAME_TEST_HOME/rejected-slot.log"
  if COGAME_AUTO_LOAD_SLOT="$slot" COGAME_CAPTURE_FRESH_SLOT=1 \
      "$GODOT_BIN" --headless --path "$ROOT_DIR" --quit-after 3 -s res://scripts/dev/ui_screenshot.gd >"$guard_log" 2>&1 ||
      ! grep -q "COGAME_AUTO_LOAD_SLOT requires a non-player save slot" "$guard_log"; then
    cat "$guard_log" >&2
    echo "Unsafe capture slot was not rejected: $slot" >&2
    exit 1
  fi
done

echo "== JSON syntax =="
jq empty data/*.json

echo "== JSON Schema =="
npm run --silent validate:data
npm run --silent check:data-contracts
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/generated_data_contracts_check.gd

echo "== Data references =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/data_reference_check.gd

echo "== Phase boundaries =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/phase_boundaries_check.gd

echo "== Deterministic replay and fuzz =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/deterministic_replay_fuzz_check.gd

echo "== Story pagination =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/story_pagination_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/story_pagination_ui_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/story_renderer_check.gd

echo "== Day, deck and config interaction =="
for check in day_landmarks deck_feedback deck_overlay_interaction config_header_interaction; do
  "$GODOT_BIN" --headless --path "$ROOT_DIR" -s "res://scripts/dev/${check}_check.gd"
done

echo "== Gamepad input =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/gamepad_input_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/gamepad_ui_check.gd

echo "== BGM system =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/bgm_system_check.gd

echo "== Diagnostics and performance budgets =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/diagnostic_bundle_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/diagnostic_ui_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/performance_budget_check.gd

echo "== Settings =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/settings_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/accessibility_ui_check.gd

echo "== Corrupt save protection =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/corrupt_save_check.gd

echo "== Save semantic hardening =="
COGAME_SAVE_SEMANTIC_SLOT="${COGAME_CHECK_SAVE_SEMANTIC_SLOT:-42}" \
COGAME_SAVE_FUTURE_SLOT="${COGAME_CHECK_SAVE_FUTURE_SLOT:-43}" \
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/save_semantic_hardening_check.gd

echo "== Curse gaze damage =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/curse_gaze_damage_check.gd

echo "== Web image paths =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/web_image_path_check.gd

echo "== Web release hardening =="
scripts/dev/web_release_hardening_check.sh
node scripts/dev/web_runtime_smoke_contract.mjs

echo "== Release supply-chain metadata =="
python3 scripts/dev/release_metadata_contract.py
python3 scripts/dev/release_workflow_contract.py

echo "== Header distortion icon =="
COGAME_PIXEL_ART_PROTOTYPE=1 \
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/header_distortion_icon_check.gd

echo "== Backflow risk visibility =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/backflow_risk_ui_check.gd

echo "== Ended save navigation =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/ended_new_game_navigation_check.gd

echo "== Title save slots =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/title_slot_presenter_check.gd

echo "== Repeat-run tempo =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/repeat_run_tempo_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/run_history_service_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/run_history_presenter_check.gd

echo "== Run mode =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/run_mode_check.gd

COGAME_TEMPO_SEEDS="${COGAME_CHECK_TEMPO_SEEDS:-101 202 303}" \
scripts/dev/repeat_run_tempo_report.sh

echo "== Normal / Hard tempo =="
COGAME_RUN_MODE_SEEDS="${COGAME_CHECK_TEMPO_SEEDS:-101 202 303}" \
scripts/dev/run_mode_tempo_report.sh

echo "== Enemy images =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/enemy_image_check.gd

echo "== Audio assets =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/audio_asset_check.gd

echo "== Day 6 defeat and Normal tempo =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/day6_defeat_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/after_combat_backflow_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/normal_tempo_check.gd

echo "== Spec regression =="
COGAME_SPEC_SLOT_BASE="$SPEC_SLOT_BASE" \
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/spec_regression.gd

echo "== Content behavior =="
COGAME_CONTENT_SLOT="${COGAME_CHECK_CONTENT_SLOT:-78}" \
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/content_behavior_check.gd

echo "== Card copy presenter =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/card_copy_presenter_check.gd

echo "== Battle renderer boundaries =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/battle_renderer_boundary_check.gd

echo "== Battle engine boundaries =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/battle_engine_boundary_check.gd

echo "== Turn and card forecasts =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/turn_forecast_check.gd
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/card_forecast_check.gd

echo "== Screen view boundaries =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/screen_view_boundary_check.gd

echo "== Audit gameplay regressions =="
COGAME_AUDIT_GAMEPLAY_SLOT="${COGAME_CHECK_AUDIT_GAMEPLAY_SLOT:-76}" \
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/audit_gameplay_regression_check.gd

echo "== Mobile night touch drag =="
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/mobile_night_touch_drag_check.gd

echo "== Encounter template report =="
COGAME_TEMPLATE_REPORT_SEEDS="${COGAME_CHECK_TEMPLATE_SEEDS:-501 502}" \
COGAME_TEMPLATE_FAIL_ON_DAY_CURVE=1 \
scripts/dev/encounter_template_report.sh

echo "== Save reload simulation =="
COGAME_SIM_SEED=1337 \
COGAME_SIM_SLOT="$SLOT" \
"$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd

echo "== Route and boss relic smoke =="
COGAME_ROUTE_SMOKE_SEEDS="${COGAME_CHECK_ROUTE_SEEDS:-101 202}" \
scripts/dev/route_smoke.sh

echo "== Multi-seed simulation =="
summary_file="$COGAME_TEST_HOME/summary.tsv"

for seed in $SEEDS; do
  echo "-- seed $seed --"
  output="$(
    COGAME_SIM_SEED="$seed" \
    COGAME_SIM_SLOT="$SLOT" \
    COGAME_SIM_VERIFY_RELOAD=0 \
    "$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd
  )"
  echo "$output"

  ending="$(awk '/^ending /{print substr($0, 8)}' <<<"$output" | tail -n 1)"
  steps="$(awk '/^steps/{print $2}' <<<"$output" | tail -n 1)"
  battles="$(awk '/^battles/{print $2}' <<<"$output" | tail -n 1)"
  avg_turns="$(awk '/^avg_battle_turns/{print $2}' <<<"$output" | tail -n 1)"
  max_turns="$(awk '/^max_battle_turns/{print $2}' <<<"$output" | tail -n 1)"
  hp="$(awk '/^day/{for (i=1;i<=NF;i++) if ($i=="hp") print $(i+1)}' <<<"$output" | tail -n 1)"
  mp="$(awk '/^day/{for (i=1;i<=NF;i++) if ($i=="mp") print $(i+1)}' <<<"$output" | tail -n 1)"
  st="$(awk '/^day/{for (i=1;i<=NF;i++) if ($i=="st") print $(i+1)}' <<<"$output" | tail -n 1)"

  if [[ -z "$steps" || -z "$battles" || -z "$avg_turns" || -z "$max_turns" ]]; then
    echo "Failed to parse simulation output for seed $seed" >&2
    exit 1
  fi
  printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" "$seed" "$steps" "$battles" "$avg_turns" "$max_turns" "${hp:-0}" "${mp:-0}" "${st:-0}" >> "$summary_file"
  echo "summary seed=$seed ending=${ending:-unknown} steps=$steps battles=$battles avg_turns=$avg_turns max_turns=$max_turns hp=${hp:-?} mp=${mp:-?} st=${st:-?}"
done

echo "== Multi-seed aggregate =="
awk -F '\t' '
  {
    count += 1
    steps += $2
    battles += $3
    avg_turns += $4
    if ($5 > max_turns) max_turns = $5
    hp += $6
    mp += $7
    st += $8
  }
  END {
    if (count == 0) {
      print "No simulation rows"
      exit 1
    }
    printf "runs=%d avg_steps=%.2f avg_battles=%.2f avg_battle_turns=%.2f max_battle_turns=%d avg_hp=%.2f avg_mp=%.2f avg_st=%.2f\n", count, steps / count, battles / count, avg_turns / count, max_turns, hp / count, mp / count, st / count
  }
' "$summary_file"

echo "== Balance seed budgets =="
python3 "$ROOT_DIR/scripts/dev/balance_seed_report.py" --validate-json "$ROOT_DIR/docs/balance_seed_report.json"
python3 "$ROOT_DIR/scripts/dev/balance_seed_report.py" --runs 3 --workers 3 >/tmp/cogame-balance-seed-smoke.json

echo "All checks passed."
