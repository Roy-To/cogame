# Balance Seed Gate

## Goal

Replace ad-hoc sequential long runs with a reproducible 100–1000 seed balance gate
that records actionable failed seeds and broad run-health metrics.

## Execution

`balance_seed_report.py` distributes deterministic seeds across normal, true, and
fiction route targets. Each worker receives an isolated Godot user-data directory so
parallel saves cannot collide. The same command supports a fast 3-seed CI smoke, a
100-seed development audit, and a 1000-seed release audit.

## Budgets

The hard-mode optimal-agent release baseline requires, per target:

- targeted ending win rate at least 0.97;
- no battle longer than 40 turns;
- average final HP at least 10.

These thresholds were set from the committed 1000-seed baseline. Alternate endings
after combat defeats remain valid gameplay outcomes; the gate detects material drift
without requiring a synthetic 100% solver success rate.

## Outputs

JSON supports machine comparison. Markdown reports wins, steps, turn length, final
HP/MP, backflows, retires, deck size, relic count, and failed seeds. A failed seed can
be replayed directly with `COGAME_SIM_SEED` and `COGAME_SIM_ROUTE_TARGET`.

## Verification

- 3-seed contract run in the standard check suite.
- Committed 1000-seed hard/optimal report.
- Full deterministic replay/fuzz and simulation suite.
