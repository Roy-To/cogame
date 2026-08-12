#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SEEDS="${COGAME_FINAL_REPORT_SEEDS:-101 202 303 404 505 606 707 808 909 1001}"
TARGETS="${COGAME_FINAL_REPORT_TARGETS:-normal true fiction}"
SLOT="${COGAME_FINAL_REPORT_SLOT:-63}"

if [[ ! -x "$GODOT_BIN" ]]; then
  echo "Godot executable not found: $GODOT_BIN" >&2
  echo "Set GODOT_BIN=/path/to/Godot to override." >&2
  exit 1
fi

rows_file="$(mktemp)"
trap 'rm -f "$rows_file"' EXIT

echo "== Final Route Rows =="
echo -e "target\tseed\tday\tloop\troute_id\tboss_id\tlabel\thp\tmax_hp\tmp\tst\ttouch\tdistortion\tdeck_size\trelic_count\tretire_count\tenergy\trelic_ids\tbackflow_count\tfinal_turns\tfinal_hp_after\tending_id"

for target in $TARGETS; do
  for seed in $SEEDS; do
    output="$(
      COGAME_SIM_SEED="$seed" \
      COGAME_SIM_SLOT="$SLOT" \
      COGAME_SIM_VERIFY_RELOAD=0 \
      COGAME_SIM_SKIP_TUTORIAL=1 \
      COGAME_SIM_FINAL_LOG=1 \
      COGAME_SIM_BATTLE_LOG=1 \
      COGAME_SIM_ROUTE_TARGET="$target" \
      "$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd
    )"
    row="$(awk -F '\t' '$1 == "final_choice_row" {print $2 "\t" $3 "\t" $4 "\t" $5 "\t" $6 "\t" $7 "\t" $8 "\t" $9 "\t" $10 "\t" $11 "\t" $12 "\t" $13 "\t" $14 "\t" $15 "\t" $16 "\t" $17 "\t" $18 "\t" $19}' <<<"$output" | tail -n 1)"
    final_battle="$(awk -F '\t' '$1 == "battle_row" && $3 == "final" {print $6 "\t" $8}' <<<"$output" | tail -n 1)"
    if [[ -z "$final_battle" ]]; then
      final_battle=$'\t'
    fi
    ending="$(awk '/^ending /{print $2}' <<<"$output" | tail -n 1)"
    if [[ -z "$row" ]]; then
      summary="$(awk '/^day /{
        for (i=1;i<=NF;i++) {
          if ($i=="hp") hp=$(i+1)
          if ($i=="mp") mp=$(i+1)
          if ($i=="touch") touch=$(i+1)
          if ($i=="distortion") distortion=$(i+1)
          if ($i=="st") st=$(i+1)
          if ($i=="backflow_count") backflow=$(i+1)
          if ($i=="retire_count") retire=$(i+1)
          if ($i=="energy") energy=$(i+1)
          if ($i=="relic_count") relic_count=$(i+1)
          if ($i=="relic_ids") relic_ids=$(i+1)
        }
        print $2 "\t" $4 "\tinstant\t\t\t" hp "\t\t" mp "\t" st "\t" touch "\t" distortion "\t\t" relic_count "\t" retire "\t" energy "\t" relic_ids "\t" backflow
      }' <<<"$output" | tail -n 1)"
      if [[ -z "$summary" ]]; then
        echo "No final route row or summary for target $target seed $seed" >&2
        echo "$output" >&2
        exit 1
      fi
      row="$seed	$summary"
    fi
    echo -e "$target\t$row\t$final_battle\t${ending:-unknown}"
    printf "%s\t%s\t%s\t%s\n" "$target" "$row" "$final_battle" "${ending:-unknown}" >> "$rows_file"
  done
done

echo "== Final Route Aggregate =="
echo -e "target\troute_id\tboss_id\tcount\tavg_hp\tavg_mp\tavg_st\tavg_backflow\tavg_touch\tavg_distortion\tavg_deck_size\tavg_relic_count\tavg_retire_count\tavg_energy\tavg_final_turns\tavg_final_hp_after\twins\tlosses_or_instant"
awk -F '\t' '
  {
    target = $1
    route = $5
    if (route == "") route = "instant"
    boss = $6
    key = target "\t" route "\t" boss
    target_id[key] = target
    route_id[key] = route
    boss_id[key] = boss
    count[key] += 1
    hp[key] += $8
    mp[key] += $10
    st[key] += $11
    touch[key] += $12
    distortion[key] += $13
    deck[key] += $14
    relics[key] += $15
    retire[key] += $16
    energy[key] += $17
    backflow[key] += $19
    if ($20 != "") {
      final_turns[key] += $20
      final_hp_after[key] += $21
      final_count[key] += 1
    }
    ending = $22
    if (ending ~ /_clear$/) {
      wins[key] += 1
    } else {
      losses[key] += 1
    }
  }
  END {
    for (key in count) {
      avg_turns = final_count[key] > 0 ? final_turns[key] / final_count[key] : 0
      avg_hp_after = final_count[key] > 0 ? final_hp_after[key] / final_count[key] : 0
      printf "%s\t%s\t%s\t%d\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%d\t%d\n", target_id[key], route_id[key], boss_id[key], count[key], hp[key] / count[key], mp[key] / count[key], st[key] / count[key], backflow[key] / count[key], touch[key] / count[key], distortion[key] / count[key], deck[key] / count[key], relics[key] / count[key], retire[key] / count[key], energy[key] / count[key], avg_turns, avg_hp_after, wins[key] + 0, losses[key] + 0
    }
  }
' "$rows_file" | sort -k1,1 -k2,2 -k4,4nr

if [[ "${COGAME_FINAL_REPORT_FAIL_ON_REGRESSION:-0}" == "1" ]]; then
  awk -F '\t' '
    ($1 == "normal" && !($5 == "instant" && $22 == "ed_normal_clear")) || ($1 != "normal" && ($5 != $1 || $22 !~ /_clear$/)) {
      print "Final route regression: target=" $1 " route=" $5 " ending=" $22 > "/dev/stderr"
      failed = 1
    }
    ($20 + 0) > 30 {
      print "Final route regression: target=" $1 " turns=" $20 " limit=30" > "/dev/stderr"
      failed = 1
    }
    END { exit failed }
  ' "$rows_file"
fi
