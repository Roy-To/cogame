#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SEEDS="${COGAME_TEMPLATE_REPORT_SEEDS:-501 502 503}"
SLOT="${COGAME_TEMPLATE_REPORT_SLOT:-65}"

if [[ ! -x "$GODOT_BIN" ]]; then
  echo "Godot executable not found: $GODOT_BIN" >&2
  echo "Set GODOT_BIN=/path/to/Godot to override." >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required for encounter template reporting." >&2
  exit 1
fi

rows_file="$(mktemp)"
trap 'rm -f "$rows_file"' EXIT

echo "== Encounter Template Rows =="
echo -e "template_id\tkind\tday\tweight\tenemy_count\tseed\tturns\tdamage_taken\tloss"

while IFS=$'\t' read -r template_id encounter_day template_weight; do
  if [[ -z "$template_id" ]]; then
    continue
  fi
  for seed in $SEEDS; do
    output="$(
      COGAME_SIM_SEED="$seed" \
      COGAME_SIM_SLOT="$SLOT" \
      COGAME_SIM_VERIFY_RELOAD=0 \
      COGAME_SIM_ENCOUNTER_TEMPLATE_ID="$template_id" \
      COGAME_SIM_ENCOUNTER_DAY="$encounter_day" \
      "$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd
    )"
    templates_json="$(awk '/^battle_templates /{print substr($0, 18)}' <<<"$output" | tail -n 1)"
    if [[ -z "$templates_json" || "$templates_json" == "[]" ]]; then
      echo "Failed to parse battle_templates for $template_id seed $seed" >&2
      echo "$output" >&2
      exit 1
    fi
    row="$(
      jq -r --arg seed "$seed" --arg day "$encounter_day" --arg weight "$template_weight" '
        .[0] |
        [
          .id,
          .kind,
          $day,
          $weight,
          .enemy_count,
          $seed,
          .max_turns,
          .avg_damage_taken,
          .losses
        ] | @tsv
      ' <<<"$templates_json"
    )"
    echo "$row"
    echo "$row" >> "$rows_file"
  done
done < <(jq -r \
  --slurpfile base data/encounter_templates.json \
  --slurpfile expansion data/encounter_templates_expansion.json \
  --slurpfile bosses data/boss_encounter_templates.json \
  --slurpfile gates data/encounter_template_gates.json '
    ($base[0] + $expansion[0] + $bosses[0])[] |
    [.id, (($gates[0][.id].days // [3])[0]), (.weight // 1)] | @tsv
  ' data/encounter_template_gates.json)

echo "== Encounter Template Aggregate =="
echo -e "template_id\tkind\tday\tenemy_count\truns\tavg_turns\tmax_turns\tavg_damage_taken\tloss_rate"

awk -F '\t' '
  {
    key = $1
    kind[key] = $2
    day[key] = $3
    enemy_count[key] = $5
    runs[key] += 1
    turns[key] += $7
    if ($7 > max_turns[key]) max_turns[key] = $7
    damage[key] += $8
    losses[key] += $9
  }
  END {
    for (key in runs) {
      printf "%s\t%s\t%d\t%d\t%d\t%.2f\t%d\t%.2f\t%.2f\n",
        key,
        kind[key],
        day[key],
        enemy_count[key],
        runs[key],
        turns[key] / runs[key],
        max_turns[key],
        damage[key] / runs[key],
        losses[key] / runs[key]
    }
  }
' "$rows_file" | sort

echo "== Common Encounter Day Curve =="
echo -e "day\tweighted_enemy_count\tweighted_turns\tweighted_damage_taken\tweighted_loss_rate\tpressure_score"
awk -F '\t' '
  $2 == "common" {
    day = $3
    weight = $4
    total_weight[day] += weight
    enemy_count[day] += $5 * weight
    turns[day] += $7 * weight
    damage[day] += $8 * weight
    losses[day] += $9 * weight
  }
  END {
    for (day = 1; day <= 6; day++) {
      if (total_weight[day] <= 0) continue
      avg_count = enemy_count[day] / total_weight[day]
      avg_turns = turns[day] / total_weight[day]
      avg_damage = damage[day] / total_weight[day]
      avg_loss = losses[day] / total_weight[day]
      pressure = avg_damage + avg_turns * 0.75 + avg_loss * 25.0
      printf "%d\t%.2f\t%.2f\t%.2f\t%.3f\t%.2f\n", day, avg_count, avg_turns, avg_damage, avg_loss, pressure
    }
  }
' "$rows_file"

if [[ "${COGAME_TEMPLATE_FAIL_ON_DAY_CURVE:-0}" == "1" ]]; then
  awk -F '\t' '
    $2 == "common" {
      day = $3
      weight = $4
      total_weight[day] += weight
      turns[day] += $7 * weight
      damage[day] += $8 * weight
      losses[day] += $9 * weight
    }
    END {
      for (day = 1; day <= 6; day++) {
        if (total_weight[day] <= 0) {
          print "Missing common encounter samples for day " day > "/dev/stderr"
          failed = 1
          continue
        }
        pressure[day] = damage[day] / total_weight[day] + (turns[day] / total_weight[day]) * 0.75 + (losses[day] / total_weight[day]) * 25.0
      }
      for (day = 2; day <= 6; day++) {
        if (pressure[day] + 0.25 < pressure[day - 1]) {
          printf "Common encounter pressure regressed from day %d (%.2f) to day %d (%.2f)\n", day - 1, pressure[day - 1], day, pressure[day] > "/dev/stderr"
          failed = 1
        }
      }
      exit failed
    }
  ' "$rows_file"
fi
