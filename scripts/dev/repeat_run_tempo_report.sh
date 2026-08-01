#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SEEDS="${COGAME_TEMPO_SEEDS:-101 202 303 404 505}"
SLOT="${COGAME_TEMPO_SLOT:-95}"

rows_file="$(mktemp)"
trap 'rm -f "$rows_file"' EXIT

for loop_index in 2 3; do
  for seed in $SEEDS; do
    output="$(
      COGAME_SIM_LOOP_INDEX="$loop_index" \
      COGAME_SIM_SKIP_TUTORIAL=1 \
      COGAME_SIM_VERIFY_RELOAD=0 \
      COGAME_SIM_SEED="$seed" \
      COGAME_SIM_SLOT="$SLOT" \
      "$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd
    )"
    runtime="$(awk '/^runtime_seconds/{print $2}' <<<"$output")"
    steps="$(awk '/^steps/{print $2}' <<<"$output")"
    battles="$(awk '/^battles/{print $2}' <<<"$output")"
    ending="$(awk '/^ending/{print $2}' <<<"$output")"
    battle_kinds="$(sed -n 's/^battle_kinds //p' <<<"$output")"
    common="$(jq -r '.common // 0' <<<"$battle_kinds")"
    elite="$(jq -r '.elite // 0' <<<"$battle_kinds")"
    boss="$(jq -r '.boss // 0' <<<"$battle_kinds")"
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
      "$loop_index" "$seed" "$runtime" "$steps" "$battles" "$common" "$elite" "$boss" "$ending" >>"$rows_file"
  done
done

echo -e "loop\truns\tavg_runtime_s\tavg_steps\tavg_battles\tavg_common\tavg_elite\tavg_boss\tclear_rate"
awk -F '\t' '
  {
    loop=$1; runs[loop]++; runtime[loop]+=$3; steps[loop]+=$4; battles[loop]+=$5;
    common[loop]+=$6; elite[loop]+=$7; boss[loop]+=$8;
    if ($9 ~ /_clear$/) clears[loop]++;
  }
  END {
    for (loop=2; loop<=3; loop++) {
      printf "%d\t%d\t%.3f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\n",
        loop, runs[loop], runtime[loop]/runs[loop], steps[loop]/runs[loop], battles[loop]/runs[loop],
        common[loop]/runs[loop], elite[loop]/runs[loop], boss[loop]/runs[loop], clears[loop]/runs[loop];
    }
  }
' "$rows_file"

awk -F '\t' '
  {
    loop=$1; runs[loop]++; steps[loop]+=$4; battles[loop]+=$5; common[loop]+=$6;
    if ($9 ~ /_clear$/) clears[loop]++;
  }
  END {
    avg_steps2=steps[2]/runs[2]; avg_steps3=steps[3]/runs[3];
    avg_battles2=battles[2]/runs[2]; avg_battles3=battles[3]/runs[3];
    avg_common2=common[2]/runs[2]; avg_common3=common[3]/runs[3];
    printf "reduction steps=%.1f%% battles=%.1f%% common=%.1f%%\n",
      100*(1-avg_steps3/avg_steps2), 100*(1-avg_battles3/avg_battles2), 100*(1-avg_common3/avg_common2);
    if (clears[2] != runs[2] || clears[3] != runs[3]) exit 1;
    if (avg_steps3 >= avg_steps2*0.85) exit 1;
    if (avg_battles3 >= avg_battles2*0.80) exit 1;
    if (avg_common3 >= avg_common2*0.65) exit 1;
  }
' "$rows_file"
