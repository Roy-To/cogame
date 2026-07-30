#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"
GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
RUNS="${COGAME_LONG_RUN_COUNT:-100}"
TARGETS="${COGAME_LONG_RUN_TARGETS:-normal true fiction}"
PROFILE="${COGAME_LONG_RUN_PROFILE:-optimal}"
MIN_WIN_RATE="${COGAME_LONG_RUN_MIN_WIN_RATE:-0.99}"
SLOT="${COGAME_LONG_RUN_SLOT:-51}"
rows_file="$(mktemp)"
trap 'rm -f "$rows_file"' EXIT

for target in $TARGETS; do
  for ((i=1; i<=RUNS; i++)); do
    seed=$((i * 101))
    output="$(COGAME_SIM_SEED="$seed" COGAME_SIM_SLOT="$SLOT" COGAME_SIM_VERIFY_RELOAD=0 COGAME_SIM_SKIP_TUTORIAL=1 COGAME_SIM_ROUTE_TARGET="$target" COGAME_SIM_AI_PROFILE="$PROFILE" "$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd)"
    ending="$(awk '/^ending /{print $2}' <<<"$output" | tail -n 1)"
    route="$(awk '/^final_route /{print $2}' <<<"$output" | tail -n 1)"
    avg_turns="$(awk '/^avg_battle_turns /{print $2}' <<<"$output" | tail -n 1)"
    max_turns="$(awk '/^max_battle_turns /{print $2}' <<<"$output" | tail -n 1)"
    summary="$(awk '/^day /{print $0}' <<<"$output" | tail -n 1)"
    hp="$(awk '{for(j=1;j<=NF;j++)if($j=="hp")print $(j+1)}' <<<"$summary")"
    retire="$(awk '{for(j=1;j<=NF;j++)if($j=="retire_count")print $(j+1)}' <<<"$summary")"
    ok=0
    [[ "$ending" == "ed_${target}_clear" && "$route" == "$target" ]] && ok=1
    printf "%s\t%d\t%d\t%s\t%s\t%s\t%s\t%s\t%s\n" "$target" "$seed" "$ok" "${ending:-unknown}" "${route:-none}" "${avg_turns:-0}" "${max_turns:-0}" "${hp:-0}" "${retire:-0}" >>"$rows_file"
    if (( ok == 0 )); then
      echo "failure target=$target seed=$seed ending=${ending:-unknown} route=${route:-none}" >&2
    fi
  done
done

echo -e "profile\ttarget\truns\twins\twin_rate\tavg_battle_turns\tmax_battle_turns\tavg_final_hp\tavg_retires"
awk -F '\t' -v profile="$PROFILE" '
  {t=$1;n[t]++;wins[t]+=$3;turns[t]+=$6;if($7>max[t])max[t]=$7;hp[t]+=$8;retire[t]+=$9}
  END{for(t in n)printf "%s\t%s\t%d\t%d\t%.4f\t%.2f\t%d\t%.2f\t%.2f\n",profile,t,n[t],wins[t],wins[t]/n[t],turns[t]/n[t],max[t],hp[t]/n[t],retire[t]/n[t]}
' "$rows_file" | sort -k2,2

awk -F '\t' -v minimum="$MIN_WIN_RATE" '
  {n[$1]++; wins[$1]+=$3}
  END {for(target in n) if(wins[target]/n[target] < minimum) {print "Long-run win rate below threshold: target=" target " rate=" wins[target]/n[target] " minimum=" minimum > "/dev/stderr"; failed=1} exit failed}
' "$rows_file"
