#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"
GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SEEDS="${COGAME_SPECIAL_REPORT_SEEDS:-501 502 503 504 505}"
SLOT="${COGAME_SPECIAL_REPORT_SLOT:-52}"

specs=(
  "pursuit_on_many_cards|boss1_alley_shadow|追跡"
  "task_deadline|boss3_sand_classroom|課題"
  "corridor_loop|boss4_endless_corridor|廊下の反復"
  "card_locking|boss5_keyring_shadow|封鎖"
  "reflect_charge|boss6_mirror_room|反射"
  "fiction_cleanse|boss7_fiction_world|理想の世界"
)

rows_file="$(mktemp)"
trap 'rm -f "$rows_file"' EXIT
echo -e "special_id\tenemy_id\tseed\tturns\tdamage_taken\ttriggers\tloss"
for spec in "${specs[@]}"; do
  IFS='|' read -r special_id enemy_id pattern <<<"$spec"
  for seed in $SEEDS; do
    output="$(COGAME_SIM_SEED="$seed" COGAME_SIM_SLOT="$SLOT" COGAME_SIM_VERIFY_RELOAD=0 COGAME_SIM_SKIP_TUTORIAL=1 COGAME_SIM_BATTLE_ONLY_ID="$enemy_id" COGAME_SIM_BATTLE_LOG=1 COGAME_SIM_RUN_LOG=1 "$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd)"
    row="$(awk -F '\t' '$1=="battle_row"{print $0}' <<<"$output" | tail -n 1)"
    turns="$(awk -F '\t' '{print $6}' <<<"$row")"
    damage="$(awk -F '\t' '{print $11}' <<<"$row")"
    loss="$(awk -F '\t' '{print $12}' <<<"$row")"
    triggers="$(awk -v p="$pattern" '$1=="run_log" && index($0,p)>0{n++} END{print n+0}' <<<"$output")"
    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n" "$special_id" "$enemy_id" "$seed" "${turns:-0}" "${damage:-0}" "$triggers" "${loss:-0}" | tee -a "$rows_file"
  done
done

echo "== Special Aggregate =="
echo -e "special_id\tenemy_id\truns\tavg_turns\tmax_turns\tavg_damage_taken\tavg_triggers\tloss_rate"
awk -F '\t' '
  { key=$1 FS $2; n[key]++; turns[key]+=$4; if($4>max[key])max[key]=$4; damage[key]+=$5; triggers[key]+=$6; losses[key]+=$7 }
  END {for(key in n) printf "%s\t%d\t%.2f\t%d\t%.2f\t%.2f\t%.2f\n",key,n[key],turns[key]/n[key],max[key],damage[key]/n[key],triggers[key]/n[key],losses[key]/n[key]}
' "$rows_file" | sort -k1,1
