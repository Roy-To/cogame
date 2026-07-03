#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SEEDS="${COGAME_FINAL_REPORT_SEEDS:-101 202 303 404 505 606 707 808 909 1001}"
SLOT="${COGAME_FINAL_REPORT_SLOT:-1}"

if [[ ! -x "$GODOT_BIN" ]]; then
  echo "Godot executable not found: $GODOT_BIN" >&2
  echo "Set GODOT_BIN=/path/to/Godot to override." >&2
  exit 1
fi

rows_file="$(mktemp)"
trap 'rm -f "$rows_file"' EXIT

echo "== Final Route Rows =="
echo -e "seed\tday\tloop\troute_id\tboss_id\tlabel\thp\tmax_hp\tmp\tst\ttouch\tdistortion\tdeck_size\trelic_count\tending_id"

for seed in $SEEDS; do
  output="$(
    COGAME_SIM_SEED="$seed" \
    COGAME_SIM_SLOT="$SLOT" \
    COGAME_SIM_VERIFY_RELOAD=0 \
    COGAME_SIM_SKIP_TUTORIAL=1 \
    COGAME_SIM_FINAL_LOG=1 \
    "$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd
  )"
  row="$(awk -F '\t' '$1 == "final_choice_row" {print $2 "\t" $3 "\t" $4 "\t" $5 "\t" $6 "\t" $7 "\t" $8 "\t" $9 "\t" $10 "\t" $11 "\t" $12 "\t" $13 "\t" $14 "\t" $15}' <<<"$output" | tail -n 1)"
  ending="$(awk '/^ending /{print $2}' <<<"$output" | tail -n 1)"
  if [[ -z "$row" ]]; then
    echo "No final route row for seed $seed" >&2
    echo "$output" >&2
    exit 1
  fi
  echo -e "$row\t${ending:-unknown}"
  printf "%s\t%s\n" "$row" "${ending:-unknown}" >> "$rows_file"
done

echo "== Final Route Aggregate =="
echo -e "route_id\tboss_id\tcount\tavg_hp\tavg_mp\tavg_st\tavg_touch\tavg_distortion\tavg_deck_size\tavg_relic_count\twins\tlosses_or_instant"
awk -F '\t' '
  {
    route = $4
    if (route == "") route = "instant"
    boss = $5
    key = route "\t" boss
    route_id[key] = route
    boss_id[key] = boss
    count[key] += 1
    hp[key] += $7
    mp[key] += $9
    st[key] += $10
    touch[key] += $11
    distortion[key] += $12
    deck[key] += $13
    relics[key] += $14
    ending = $15
    if (ending ~ /_clear$/) {
      wins[key] += 1
    } else {
      losses[key] += 1
    }
  }
  END {
    for (key in count) {
      printf "%s\t%s\t%d\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%d\t%d\n", route_id[key], boss_id[key], count[key], hp[key] / count[key], mp[key] / count[key], st[key] / count[key], touch[key] / count[key], distortion[key] / count[key], deck[key] / count[key], relics[key] / count[key], wins[key] + 0, losses[key] + 0
    }
  }
' "$rows_file" | sort -k1,1 -k3,3nr
