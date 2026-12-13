#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SEEDS="${COGAME_RUN_MODE_SEEDS:-101 202 303 404 505}"
SLOT="${COGAME_RUN_MODE_SLOT:-94}"
PROFILE="${COGAME_SIM_AI_PROFILE:-optimal}"

rows_file="$(mktemp)"
trap 'rm -f "$rows_file"' EXIT

for run_mode in normal hard; do
  for seed in $SEEDS; do
    output="$(
      COGAME_SIM_BATTLE_LOG=1 \
      COGAME_SIM_LOOP_INDEX=2 \
      COGAME_SIM_RUN_MODE="$run_mode" \
      COGAME_SIM_SKIP_TUTORIAL=1 \
      COGAME_SIM_VERIFY_RELOAD=0 \
      COGAME_SIM_SEED="$seed" \
      COGAME_SIM_SLOT="$SLOT" \
      "$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd
    )"
    runtime="$(awk '/^runtime_seconds/{print $2}' <<<"$output")"
    steps="$(awk '/^steps/{print $2}' <<<"$output")"
    battles="$(awk '/^battles/{print $2}' <<<"$output")"
    battle_turn_total="$(awk '/^battle_turn_total/{print $2}' <<<"$output")"
    day2_boss_turns="$(awk -F '\t' '$1=="battle_row" && $3=="boss" && $7==2 {print $6; exit}' <<<"$output")"
    ending="$(awk '/^ending/{print $2}' <<<"$output")"
    final_mp="$(awk '/^final_mp/{print $2}' <<<"$output")"
    deck_size="$(awk '/^deck_size/{print $2}' <<<"$output")"
    relic_count="$(awk '/^relic_count/{print $2}' <<<"$output")"
    summary="$(awk '/^day /{print $0}' <<<"$output" | tail -n 1)"
    retire_count="$(awk '{for(i=1;i<=NF;i++)if($i=="retire_count")print $(i+1)}' <<<"$summary")"
    battle_kinds="$(sed -n 's/^battle_kinds //p' <<<"$output")"
    common="$(jq -r '.common // 0' <<<"$battle_kinds")"
    elite="$(jq -r '.elite // 0' <<<"$battle_kinds")"
    boss="$(jq -r '.boss // 0' <<<"$battle_kinds")"
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
      "$PROFILE" "$run_mode" "$seed" "$runtime" "$steps" "$battles" "$battle_turn_total" "$common" "$elite" "$boss" "$ending" "$final_mp" "$deck_size" "$relic_count" "${retire_count:-0}" "$day2_boss_turns" >>"$rows_file"
  done
done

echo -e "profile\tmode\truns\tavg_runtime_s\tavg_steps\tavg_battles\tavg_turns_per_battle\tavg_common\tavg_elite\tavg_boss\tclear_rate\tavg_final_mp\tavg_deck_size\tavg_relic_count\tavg_retires\tavg_day2_boss_turns"
awk -F '\t' '
  {
    mode=$2; runs[mode]++; runtime[mode]+=$4; steps[mode]+=$5; battles[mode]+=$6;
    turns[mode]+=$7; common[mode]+=$8; elite[mode]+=$9; boss[mode]+=$10; final_mp[mode]+=$12;
    deck[mode]+=$13; relic[mode]+=$14; retire[mode]+=$15;
    if ($16 != "") { day2_turns[mode]+=$16; day2_count[mode]++; }
    if ($11 ~ /_clear$/) clears[mode]++;
  }
  END {
    for (i=1; i<=2; i++) {
      mode=i == 1 ? "normal" : "hard";
      day2_avg=day2_count[mode] ? sprintf("%.2f", day2_turns[mode]/day2_count[mode]) : "n/a";
      printf "%s\t%s\t%d\t%.3f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%s\n",
        profile, mode, runs[mode], runtime[mode]/runs[mode], steps[mode]/runs[mode], battles[mode]/runs[mode],
        turns[mode]/battles[mode], common[mode]/runs[mode], elite[mode]/runs[mode], boss[mode]/runs[mode], clears[mode]/runs[mode],
        final_mp[mode]/runs[mode], deck[mode]/runs[mode], relic[mode]/runs[mode], retire[mode]/runs[mode], day2_avg;
    }
    step_reduction=100*(1-steps["normal"]/steps["hard"]);
    battle_reduction=100*(1-battles["normal"]/battles["hard"]);
    printf "normal_reduction steps=%.1f%% battles=%.1f%% common=%.1f%%\n",
      step_reduction, battle_reduction, 100*(1-common["normal"]/common["hard"]);
    if (steps["normal"] >= steps["hard"]) exit 1;
    if (common["normal"] >= common["hard"]) exit 1;
    if (clears["normal"]/runs["normal"] < clears["hard"]/runs["hard"] - 0.10) exit 1;
  }
' profile="$PROFILE" "$rows_file"
