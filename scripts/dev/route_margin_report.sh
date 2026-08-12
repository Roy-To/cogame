#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"
GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SEEDS="${COGAME_MARGIN_REPORT_SEEDS:-101 202 303 404 505 606 707 808 909 1001}"
TARGETS="${COGAME_MARGIN_REPORT_TARGETS:-normal true fiction}"
SLOT="${COGAME_MARGIN_REPORT_SLOT:-53}"
rows_file="$(mktemp)"
trap 'rm -f "$rows_file"' EXIT

echo -e "target\tseed\tactual_route\tbackflow\ttouch\tdistortion\tretire\tbackflow_margin\ttouch_margin\tdistortion_margin\tretire_margin"
for target in $TARGETS; do
  backflow_max="$(jq -r --arg target "$target" '.routes[$target].backflow_max // 999' data/ending_rules.json)"
  touch_min="$(jq -r --arg target "$target" '.routes[$target].touch_min // 0' data/ending_rules.json)"
  distortion_min="$(jq -r --arg target "$target" '.routes[$target].distortion_min // 0' data/ending_rules.json)"
  distortion_max="$(jq -r --arg target "$target" '.routes[$target].distortion_max // 999' data/ending_rules.json)"
  retire_max="$(jq -r --arg target "$target" '.routes[$target].retire_max // 999' data/ending_rules.json)"
  for seed in $SEEDS; do
    output="$(COGAME_SIM_SEED="$seed" COGAME_SIM_SLOT="$SLOT" COGAME_SIM_VERIFY_RELOAD=0 COGAME_SIM_SKIP_TUTORIAL=1 COGAME_SIM_FINAL_LOG=1 COGAME_SIM_ROUTE_TARGET="$target" "$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd)"
	    row="$(awk -F '\t' '$1=="final_choice_row"{print $0}' <<<"$output" | tail -n 1)"
	    if [[ -n "$row" ]]; then
	      actual="$(awk -F '\t' '{print $5}' <<<"$row")"
	      backflow="$(awk -F '\t' '{print $19}' <<<"$row")"
	      touch="$(awk -F '\t' '{print $12}' <<<"$row")"
	      distortion="$(awk -F '\t' '{print $13}' <<<"$row")"
	      retire="$(awk -F '\t' '{print $16}' <<<"$row")"
	    else
	      actual="$(awk '/^ending /{if($2=="ed_normal_clear") print "normal"; else print "instant"}' <<<"$output" | tail -n 1)"
	      summary="$(awk '/^day /{print}' <<<"$output" | tail -n 1)"
	      backflow="$(awk '{for(i=1;i<=NF;i++)if($i=="backflow_count")print $(i+1)}' <<<"$summary")"
	      touch="$(awk '{for(i=1;i<=NF;i++)if($i=="touch")print $(i+1)}' <<<"$summary")"
	      distortion="$(awk '{for(i=1;i<=NF;i++)if($i=="distortion")print $(i+1)}' <<<"$summary")"
	      retire="$(awk '{for(i=1;i<=NF;i++)if($i=="retire_count")print $(i+1)}' <<<"$summary")"
	    fi
    backflow_margin=$((backflow_max - backflow))
    touch_margin=$((touch - touch_min))
    if (( distortion_min > 0 )); then distortion_margin=$((distortion - distortion_min)); else distortion_margin=$((distortion_max - distortion)); fi
    if (( retire_max < 999 )); then retire_margin=$((retire_max - retire)); else retire_margin=999; fi
    printf "%s\t%s\t%s\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\n" "$target" "$seed" "${actual:-none}" "$backflow" "$touch" "$distortion" "$retire" "$backflow_margin" "$touch_margin" "$distortion_margin" "$retire_margin" | tee -a "$rows_file"
  done
done

echo "== Route Margin Aggregate =="
echo -e "target\truns\ttarget_routes\tmin_backflow_margin\tavg_backflow_margin\tmin_touch_margin\tmin_distortion_margin\tmin_retire_margin"
awk -F '\t' '
  { t=$1; n[t]++; hit[t]+=($3==t); mp[t]+=$8; if(!(t in min_mp)||$8<min_mp[t])min_mp[t]=$8; if(!(t in min_touch)||$9<min_touch[t])min_touch[t]=$9; if(!(t in min_dist)||$10<min_dist[t])min_dist[t]=$10; if(!(t in min_retire)||$11<min_retire[t])min_retire[t]=$11 }
  END {for(t in n) printf "%s\t%d\t%d\t%d\t%.2f\t%d\t%d\t%d\n",t,n[t],hit[t],min_mp[t],mp[t]/n[t],min_touch[t],min_dist[t],min_retire[t]}
' "$rows_file" | sort -k1,1
