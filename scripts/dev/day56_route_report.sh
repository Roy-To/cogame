#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SEEDS="${COGAME_DAY56_REPORT_SEEDS:-101 202 303 404 505 606 707 808 909 1001}"
TARGETS="${COGAME_DAY56_REPORT_TARGETS:-normal true fiction}"
SLOT="${COGAME_DAY56_REPORT_SLOT:-64}"

if [[ ! -x "$GODOT_BIN" ]]; then
  echo "Godot executable not found: $GODOT_BIN" >&2
  echo "Set GODOT_BIN=/path/to/Godot to override." >&2
  exit 1
fi

rows_file="$(mktemp)"
runs_file="$(mktemp)"
trap 'rm -f "$rows_file" "$runs_file"' EXIT

echo "== Day5-6 Route Rows =="
echo -e "target\tseed\tday\tkind\tid\tname\tturns\thp_after\ttemplate_id\tenemy_count\tdamage_taken\tloss"

for target in $TARGETS; do
  for seed in $SEEDS; do
    output="$(
      COGAME_SIM_SEED="$seed" \
      COGAME_SIM_SLOT="$SLOT" \
      COGAME_SIM_VERIFY_RELOAD=0 \
      COGAME_SIM_SKIP_TUTORIAL=1 \
      COGAME_SIM_BATTLE_LOG=1 \
      COGAME_SIM_ROUTE_TARGET="$target" \
      "$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd
    )"
    ending="$(awk '/^ending /{print $2}' <<<"$output" | tail -n 1)"
    final_route="$(awk '/^final_route /{print $2}' <<<"$output" | tail -n 1)"
    summary="$(awk '/^day /{print $0}' <<<"$output" | tail -n 1)"
    hp="$(awk '{for (i=1;i<=NF;i++) if ($i=="hp") print $(i+1)}' <<<"$summary")"
    mp="$(awk '{for (i=1;i<=NF;i++) if ($i=="mp") print $(i+1)}' <<<"$summary")"
    st="$(awk '{for (i=1;i<=NF;i++) if ($i=="st") print $(i+1)}' <<<"$summary")"
    energy="$(awk '{for (i=1;i<=NF;i++) if ($i=="energy") print $(i+1)}' <<<"$summary")"
    relic_count="$(awk '{for (i=1;i<=NF;i++) if ($i=="relic_count") print $(i+1)}' <<<"$summary")"
    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" "$target" "$seed" "${ending:-unknown}" "${final_route:-}" "${hp:-0}" "${mp:-0}" "${st:-0}" "${energy:-0}" "${relic_count:-0}" >> "$runs_file"

    rows="$(awk -F '\t' '$1 == "battle_row" && ($7 == 5 || $7 == 6) {
      print $2 "\t" $7 "\t" $3 "\t" $4 "\t" $5 "\t" $6 "\t" $8 "\t" $9 "\t" $10 "\t" $11 "\t" $12
    }' <<<"$output")"
    if [[ -n "$rows" ]]; then
      while IFS= read -r row; do
        echo -e "$target\t$row"
        printf "%s\t%s\n" "$target" "$row" >> "$rows_file"
      done <<<"$rows"
    fi
  done
done

echo "== Day5-6 Run Aggregate =="
echo -e "target\truns\twins\tlosses\ttarget_route_runs\ttarget_route_wins\tavg_final_hp\tavg_final_mp\tavg_final_st\tavg_energy\tavg_relic_count"
awk -F '\t' '
  {
    target = $1
    ending = $3
    route = $4
    count[target] += 1
    if (ending ~ /_clear$/) {
      wins[target] += 1
    } else {
      losses[target] += 1
    }
    if (route == target) {
      target_route_runs[target] += 1
      if (ending ~ /_clear$/) {
        target_route_wins[target] += 1
      }
    }
    hp[target] += $5
    mp[target] += $6
    st[target] += $7
    energy[target] += $8
    relics[target] += $9
  }
  END {
    for (target in count) {
      printf "%s\t%d\t%d\t%d\t%d\t%d\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\n", target, count[target], wins[target] + 0, losses[target] + 0, target_route_runs[target] + 0, target_route_wins[target] + 0, hp[target] / count[target], mp[target] / count[target], st[target] / count[target], energy[target] / count[target], relics[target] / count[target]
    }
  }
' "$runs_file" | sort -k1,1

echo "== Day5-6 Battle Aggregate =="
echo -e "target\tday\tkind\tid\tname\tcount\tavg_turns\tmax_turns\tavg_damage_taken\tloss_rate\tavg_hp_after"
awk -F '\t' '
  {
    target = $1
    day = $3
    kind = $4
    id = $5
    name = $6
    key = target "\t" day "\t" kind "\t" id
    target_id[key] = target
    day_id[key] = day
    kind_id[key] = kind
    row_id[key] = id
    row_name[key] = name
    count[key] += 1
    turns[key] += $7
    if ($7 > max_turns[key]) max_turns[key] = $7
    hp_after[key] += $8
    damage[key] += $11
    losses[key] += $12
  }
  END {
    for (key in count) {
      printf "%s\t%s\t%s\t%s\t%s\t%d\t%.2f\t%d\t%.2f\t%.2f\t%.2f\n", target_id[key], day_id[key], kind_id[key], row_id[key], row_name[key], count[key], turns[key] / count[key], max_turns[key], damage[key] / count[key], losses[key] / count[key], hp_after[key] / count[key]
    }
  }
' "$rows_file" | sort -k1,1 -k2,2n -k3,3 -k7,7nr -k4,4

echo "== Day5-6 Template Aggregate =="
echo -e "target\tday\ttemplate_id\tkind\tenemy_count\tcount\tavg_turns\tmax_turns\tavg_damage_taken\tloss_rate"
awk -F '\t' '
  $9 != "" {
    target = $1
    day = $3
    kind = $4
    template_id = $9
    enemy_count = $10
    key = target "\t" day "\t" template_id
    target_id[key] = target
    day_id[key] = day
    template[key] = template_id
    kind_id[key] = kind
    enemy_counts[key] = enemy_count
    count[key] += 1
    turns[key] += $7
    if ($7 > max_turns[key]) max_turns[key] = $7
    damage[key] += $11
    losses[key] += $12
  }
  END {
    for (key in count) {
      printf "%s\t%s\t%s\t%s\t%s\t%d\t%.2f\t%d\t%.2f\t%.2f\n", target_id[key], day_id[key], template[key], kind_id[key], enemy_counts[key], count[key], turns[key] / count[key], max_turns[key], damage[key] / count[key], losses[key] / count[key]
    }
  }
' "$rows_file" | sort -k1,1 -k2,2n -k7,7nr -k3,3

if [[ "${COGAME_DAY56_FAIL_ON_REGRESSION:-0}" == "1" ]]; then
  awk -F '\t' '
    {
      limit = 40
      if ($4 == "common") limit = 20
      else if ($4 == "elite") limit = 25
      else if ($4 == "final") limit = 30
      if (($12 + 0) > 0) {
        print "Day5-6 regression: battle loss target=" $1 " day=" $3 " id=" $5 > "/dev/stderr"
        failed = 1
      }
      if (($7 + 0) > limit) {
        print "Day5-6 regression: long battle target=" $1 " day=" $3 " id=" $5 " turns=" $7 " limit=" limit > "/dev/stderr"
        failed = 1
      }
    }
    END { exit failed }
  ' "$rows_file"
  awk -F '\t' '
    $3 !~ /_clear$/ || $4 != $1 {
      print "Day5-6 regression: route result target=" $1 " ending=" $3 " route=" $4 > "/dev/stderr"
      failed = 1
    }
    END { exit failed }
  ' "$runs_file"
fi
