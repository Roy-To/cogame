#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

turn_report="$(mktemp)"
benchmark_report="$(mktemp)"
full_aggregate="$(mktemp)"
bench_aggregate="$(mktemp)"
trap 'rm -f "$turn_report" "$benchmark_report" "$full_aggregate" "$bench_aggregate"' EXIT

scripts/dev/battle_turn_report.sh > "$turn_report"
scripts/dev/battle_benchmark.sh > "$benchmark_report"

awk -F '\t' '
  /^== Battle Turn Aggregate ==/ { found = 1; next }
  found && $1 ~ /^(boss|common|elite|final)$/ { print }
' "$turn_report" > "$full_aggregate"

awk -F '\t' '
  /^== Battle Benchmark Aggregate ==/ { found = 1; next }
  found && $1 ~ /^(boss|common|elite|final)$/ { print }
' "$benchmark_report" > "$bench_aggregate"

echo "== Full-run Battle Aggregate =="
echo -e "kind\tid\tname\tcount\tavg_turns\tmax_turns\tavg_hp_after"
cat "$full_aggregate"

echo "== Isolated Benchmark Aggregate =="
echo -e "kind\tid\tname\tcount\tavg_turns\tmax_turns\tavg_hp_after"
cat "$bench_aggregate"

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
