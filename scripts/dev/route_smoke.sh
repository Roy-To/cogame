#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SEEDS="${COGAME_ROUTE_SMOKE_SEEDS:-101 202}"
TARGETS="${COGAME_ROUTE_SMOKE_TARGETS:-normal true fiction}"
SLOT="${COGAME_ROUTE_SMOKE_SLOT:-79}"

if [[ ! -x "$GODOT_BIN" ]]; then
  echo "Godot executable not found: $GODOT_BIN" >&2
  exit 1
fi

echo -e "target\tseed\tending\tfinal_route\tenergy\texpected_energy\trelic_count"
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
    energy="$(awk '{for (i=1;i<=NF;i++) if ($i=="energy") print $(i+1)}' <<<"$summary")"
    relic_count="$(awk '{for (i=1;i<=NF;i++) if ($i=="relic_count") print $(i+1)}' <<<"$summary")"
    relic_ids="$(awk '{for (i=1;i<=NF;i++) if ($i=="relic_ids") print $(i+1)}' <<<"$summary")"
    expected_energy=3
    IFS=',' read -r -a owned_relics <<<"${relic_ids:-}"
    for relic_id in "${owned_relics[@]}"; do
      [[ -z "$relic_id" ]] && continue
      energy_add="$(jq -r --arg id "$relic_id" '[.[] | select(.id == $id) | .on_gain_effects[]? | select(.op == "base_energy_add") | .amount] | add // 0' data/relics.json)"
      expected_energy=$((expected_energy + energy_add))
    done
    echo -e "$target\t$seed\t${ending:-unknown}\t${final_route:-none}\t${energy:-0}\t$expected_energy\t${relic_count:-0}"
    if [[ "$final_route" != "$target" || "$ending" != "ed_${target}_clear" ]]; then
      echo "Route smoke failed for target=$target seed=$seed" >&2
      exit 1
    fi
    if (( ${energy:-0} != expected_energy )); then
      echo "Relic energy progression failed for target=$target seed=$seed: energy=${energy:-0} expected=$expected_energy" >&2
      exit 1
    fi
    long_battle="$(awk -F '\t' '
      $1 == "battle_row" {
        limit = 40
        if ($3 == "common") limit = 20
        else if ($3 == "elite") limit = 25
        else if ($3 == "final") limit = 30
        if (($6 + 0) > limit) print $3 ":" $4 ":" $6 ">" limit
      }
    ' <<<"$output" | head -n 1)"
    if [[ -n "$long_battle" ]]; then
      echo "Abnormally long battle for target=$target seed=$seed: $long_battle" >&2
      exit 1
    fi
  done
done
