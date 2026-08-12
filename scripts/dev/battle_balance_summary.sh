#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

turn_report="$(mktemp)"
benchmark_report="$(mktemp)"
template_report="$(mktemp)"
day56_report="$(mktemp)"
full_aggregate="$(mktemp)"
bench_aggregate="$(mktemp)"
template_aggregate="$(mktemp)"
day56_run_aggregate="$(mktemp)"
day56_battle_aggregate="$(mktemp)"
trap 'rm -f "$turn_report" "$benchmark_report" "$template_report" "$day56_report" "$full_aggregate" "$bench_aggregate" "$template_aggregate" "$day56_run_aggregate" "$day56_battle_aggregate"' EXIT

scripts/dev/battle_turn_report.sh > "$turn_report"
scripts/dev/battle_benchmark.sh > "$benchmark_report"
scripts/dev/encounter_template_report.sh > "$template_report"
scripts/dev/day56_route_report.sh > "$day56_report"

awk -F '\t' '
  /^== Battle Turn Aggregate ==/ { found = 1; next }
  found && $1 ~ /^(boss|common|elite|final)$/ { print }
' "$turn_report" > "$full_aggregate"

awk -F '\t' '
  /^== Battle Benchmark Aggregate ==/ { found = 1; next }
  found && $1 ~ /^(boss|common|elite|final)$/ { print }
' "$benchmark_report" > "$bench_aggregate"

awk -F '\t' '
  /^== Encounter Template Aggregate ==/ { found = 1; next }
  found && $1 != "template_id" && NF >= 9 { print }
' "$template_report" > "$template_aggregate"

awk -F '\t' '
  /^== Day5-6 Run Aggregate ==/ { found = 1; next }
  found && $1 != "target" && NF >= 9 { print }
  /^== Day5-6 Battle Aggregate ==/ { found = 0 }
' "$day56_report" > "$day56_run_aggregate"

awk -F '\t' '
  /^== Day5-6 Battle Aggregate ==/ { found = 1; next }
  found && $1 != "target" && NF >= 11 { print }
  /^== Day5-6 Template Aggregate ==/ { found = 0 }
' "$day56_report" > "$day56_battle_aggregate"

echo "== Full-run Battle Aggregate =="
echo -e "kind\tid\tname\tcount\tavg_turns\tmax_turns\tavg_hp_after"
cat "$full_aggregate"

echo "== Isolated Benchmark Aggregate =="
echo -e "kind\tid\tname\tcount\tavg_turns\tmax_turns\tavg_hp_after"
cat "$bench_aggregate"

echo "== Encounter Template Aggregate =="
echo -e "template_id\tkind\tday\tenemy_count\truns\tavg_turns\tmax_turns\tavg_damage_taken\tloss_rate"
cat "$template_aggregate"

echo "== Day5-6 Run Aggregate =="
echo -e "target\truns\twins\tlosses\ttarget_route_runs\ttarget_route_wins\tavg_final_hp\tavg_final_mp\tavg_final_st\tavg_energy\tavg_relic_count"
cat "$day56_run_aggregate"

echo "== Day5-6 Battle Aggregate =="
echo -e "target\tday\tkind\tid\tname\tcount\tavg_turns\tmax_turns\tavg_damage_taken\tloss_rate\tavg_hp_after"
cat "$day56_battle_aggregate"

echo "== Balance Findings =="
echo -e "source\tseverity\tkind\tid\tname\tcount\tavg_turns\tmax_turns\tnote"

awk -F '\t' -v source="full_run" '
  function min_turns(kind) {
    if (kind == "common") return 3
    if (kind == "elite") return 6
    if (kind == "boss") return 6
    if (kind == "final") return 8
    return 0
  }
  function max_turns_for(kind) {
    if (kind == "common") return 6
    if (kind == "elite") return 10
    if (kind == "boss") return 14
    if (kind == "final") return 14
    return 999
  }
  {
    kind = $1
    id = $2
    name = $3
    count = $4 + 0
    avg = $5 + 0
    max_turns = $6 + 0
    min = min_turns(kind)
    max = max_turns_for(kind)
    if (count < 3) {
      printf "%s\tinfo\t%s\t%s\t%s\t%d\t%.2f\t%d\tlow sample count\n", source, kind, id, name, count, avg, max_turns
    }
    if (avg < min) {
      printf "%s\twarn\t%s\t%s\t%s\t%d\t%.2f\t%d\tbelow target %.0f-%.0f turns\n", source, kind, id, name, count, avg, max_turns, min, max
    } else if (avg > max) {
      printf "%s\twarn\t%s\t%s\t%s\t%d\t%.2f\t%d\tabove target %.0f-%.0f turns\n", source, kind, id, name, count, avg, max_turns, min, max
    }
  }
' "$full_aggregate"

awk -F '\t' -v source="isolated" '
  function min_turns(kind) {
    if (kind == "common") return 3
    if (kind == "elite") return 6
    if (kind == "boss") return 7
    if (kind == "final") return 8
    return 0
  }
  function max_turns_for(kind) {
    if (kind == "common") return 6
    if (kind == "elite") return 10
    if (kind == "boss") return 14
    if (kind == "final") return 14
    return 999
  }
  {
    kind = $1
    id = $2
    name = $3
    count = $4 + 0
    avg = $5 + 0
    max_turns = $6 + 0
    min = min_turns(kind)
    max = max_turns_for(kind)
    if (avg < min) {
      printf "%s\twarn\t%s\t%s\t%s\t%d\t%.2f\t%d\tbelow target %.0f-%.0f turns\n", source, kind, id, name, count, avg, max_turns, min, max
    } else if (avg > max) {
      printf "%s\twarn\t%s\t%s\t%s\t%d\t%.2f\t%d\tabove target %.0f-%.0f turns\n", source, kind, id, name, count, avg, max_turns, min, max
    }
  }
' "$bench_aggregate"

awk -F '\t' -v source="template" '
  function min_turns(kind) {
    if (kind == "common") return 3
    if (kind == "elite") return 6
    return 0
  }
  function max_turns_for(kind) {
    if (kind == "common") return 6
    if (kind == "elite") return 10
    return 999
  }
  {
    id = $1
    kind = $2
    day = $3 + 0
    enemy_count = $4 + 0
    count = $5 + 0
    avg = $6 + 0
    max_turns = $7 + 0
    avg_damage = $8 + 0
    loss_rate = $9 + 0
    min = min_turns(kind)
    max = max_turns_for(kind)
    if (avg < min) {
      printf "%s\twarn\t%s\t%s\tday %d / %d enemies\t%d\t%.2f\t%d\tbelow target %.0f-%.0f turns, avg_damage %.2f, loss_rate %.2f\n", source, kind, id, day, enemy_count, count, avg, max_turns, min, max, avg_damage, loss_rate
    } else if (avg > max) {
      printf "%s\twarn\t%s\t%s\tday %d / %d enemies\t%d\t%.2f\t%d\tabove target %.0f-%.0f turns, avg_damage %.2f, loss_rate %.2f\n", source, kind, id, day, enemy_count, count, avg, max_turns, min, max, avg_damage, loss_rate
    }
    if (loss_rate > 0.0) {
      printf "%s\twarn\t%s\t%s\tday %d / %d enemies\t%d\t%.2f\t%d\tloss_rate %.2f, avg_damage %.2f\n", source, kind, id, day, enemy_count, count, avg, max_turns, loss_rate, avg_damage
    }
  }
' "$template_aggregate"

awk -F '\t' -v source="day56" '
  function min_turns(kind) {
    if (kind == "common") return 3
    if (kind == "elite") return 6
    if (kind == "boss") return 7
    return 0
  }
  function max_turns_for(kind) {
    if (kind == "common") return 6
    if (kind == "elite") return 10
    if (kind == "boss") return 14
    return 999
  }
  {
    target = $1
    day = $2
    kind = $3
    id = $4
    name = $5
    count = $6 + 0
    avg = $7 + 0
    max_turns = $8 + 0
    avg_damage = $9 + 0
    loss_rate = $10 + 0
    min = min_turns(kind)
    max = max_turns_for(kind)
    label = target "/day" day
    if (avg < min) {
      printf "%s\twarn\t%s\t%s\t%s\t%d\t%.2f\t%d\t%s below target %.0f-%.0f turns, avg_damage %.2f, loss_rate %.2f\n", source, kind, id, name, count, avg, max_turns, label, min, max, avg_damage, loss_rate
    } else if (avg > max) {
      printf "%s\twarn\t%s\t%s\t%s\t%d\t%.2f\t%d\t%s above target %.0f-%.0f turns, avg_damage %.2f, loss_rate %.2f\n", source, kind, id, name, count, avg, max_turns, label, min, max, avg_damage, loss_rate
    }
    if (loss_rate > 0.0) {
      printf "%s\twarn\t%s\t%s\t%s\t%d\t%.2f\t%d\t%s loss_rate %.2f, avg_damage %.2f\n", source, kind, id, name, count, avg, max_turns, label, loss_rate, avg_damage
    }
  }
' "$day56_battle_aggregate"
