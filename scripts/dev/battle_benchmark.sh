#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SEEDS="${COGAME_BATTLE_BENCH_SEEDS:-101 202 303}"
IDS="${COGAME_BATTLE_BENCH_IDS:-}"
SLOT="${COGAME_BATTLE_BENCH_SLOT:-62}"

if [[ ! -x "$GODOT_BIN" ]]; then
  echo "Godot executable not found: $GODOT_BIN" >&2
  echo "Set GODOT_BIN=/path/to/Godot to override." >&2
  exit 1
fi

if [[ -z "$IDS" ]]; then
  if ! command -v jq >/dev/null 2>&1; then
    echo "jq is required when COGAME_BATTLE_BENCH_IDS is not set." >&2
    exit 1
  fi
  IDS="$(jq -r '.[].id' data/enemies.json data/bosses.json)"
fi

rows_file="$(mktemp)"
trap 'rm -f "$rows_file"' EXIT

echo "== Battle Benchmark Rows =="
echo -e "seed\tkind\tid\tname\tturns\tday\thp_after"

for id in $IDS; do
  for seed in $SEEDS; do
    output="$(
      COGAME_SIM_SEED="$seed" \
      COGAME_SIM_SLOT="$SLOT" \
      COGAME_SIM_VERIFY_RELOAD=0 \
      COGAME_SIM_BATTLE_LOG=1 \
      COGAME_SIM_BATTLE_ONLY_ID="$id" \
      "$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd
    )"
    row="$(awk -F '\t' '$1 == "battle_row" {print $2 "\t" $3 "\t" $4 "\t" $5 "\t" $6 "\t" $7 "\t" $8}' <<<"$output" | tail -n 1)"
    if [[ -z "$row" ]]; then
      echo "No benchmark row for id=$id seed=$seed" >&2
      echo "$output" >&2
      exit 1
    fi
    echo "$row"
    printf "%s\n" "$row" >> "$rows_file"
  done
done

echo "== Battle Benchmark Aggregate =="
echo -e "kind\tid\tname\tcount\tavg_turns\tmax_turns\tavg_hp_after"
awk -F '\t' '
  {
    key = $2 "\t" $3
    kind[key] = $2
    id[key] = $3
    name[key] = $4
    count[key] += 1
    turns[key] += $5
    if ($5 > max_turns[key]) max_turns[key] = $5
    hp_after[key] += $7
  }
  END {
    for (key in count) {
      printf "%s\t%s\t%s\t%d\t%.2f\t%d\t%.2f\n", kind[key], id[key], name[key], count[key], turns[key] / count[key], max_turns[key], hp_after[key] / count[key]
    }
  }
' "$rows_file" | sort -k1,1 -k5,5nr -k2,2
