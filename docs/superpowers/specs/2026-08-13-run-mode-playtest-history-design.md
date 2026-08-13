# Run Mode Playtest History Design

## Problem and intended outcome

Normal and Hard now have distinct route, enemy-damage, and recovery rules. Engineering simulations can compare them by seed, but the in-game completed-run history still aggregates pacing mainly by `Loop 2` versus `Loop 3+`. It does not show whether real Normal or Hard runs clear, accumulate Retires, or differ in practical completion rate.

The next pass should make local playtest history useful for tuning the approved `10%` enemy-damage and `25%` injury-retention values. It should preserve the existing repeat-run tempo comparison while adding a compact mode-specific difficulty view.

## Current behavior and relevant code paths

- `scripts/core/run_director.gd::_record_run_history()` stores mode, loop group, ending, active time, phase time, and battle count for up to 100 completed runs.
- `RunDirector.run_history_average()` aggregates only by `loop2` or `loop3_plus` group.
- `scripts/core/save_manager.gd::_normalize_run_history()` migrates every saved history row into a fixed backward-compatible shape.
- `scripts/main.gd::_ending_result_detail()` shows the current run and Loop2/Loop3+ averages.
- `scripts/main.gd::_refresh_config_run_history()` shows Loop2/Loop3+ averages and the latest five runs.
- History already stores `run_mode`, but does not store `retire_count`.

## Scope

1. Store `retire_count` in each newly completed run-history row.
2. Preserve legacy rows without inventing a zero-Retire result for them.
3. Add a mode aggregation for non-tutorial history:
   - total runs;
   - clear runs and clear rate;
   - average Retire count over rows where that metric exists.
4. Treat `ed_normal_clear`, `ed_true_clear`, `ed_fiction_clear`, and `ed_secret_margin` as main-game clears. Other non-tutorial endings count as non-clears.
5. Show the current run's Retire count in the ending detail.
6. Show compact Normal and Hard difficulty summaries in Config above the existing Loop2/Loop3+ pacing summaries.
7. Add the current mode's local clear/Retire summary to the ending comparison.
8. Add `Retire N` to recent-run rows when the stored metric is available.

## Non-goals

- No gameplay, difficulty, route, reward, ending-condition, or mode-value changes.
- No cloud analytics, network telemetry, player identifier, or automatic external upload.
- No replacement of the existing Loop2/Loop3+ time and battle-count comparison.
- No inferred Retire count for legacy history rows.
- No save-version bump solely for an optional history field.

## Proposed design

### History data and compatibility

New rows from `_record_run_history()` add:

```json
"retire_count": 1
```

Normalization uses `-1` as the internal sentinel for a legacy/unavailable metric. New gameplay always records `0` or greater. This prevents old history from artificially making Normal or Hard look easier.

Unknown, negative, or malformed values normalize to `-1`; valid non-negative values are preserved. Existing history size and save structure remain unchanged.

### Aggregation

Add a mode-oriented aggregate that ignores `group == "tutorial"` and filters by sanitized `run_mode`.

The returned shape contains:

- `count`;
- `clear_count`;
- `clear_rate` in `0.0...1.0`;
- `retire_sample_count`;
- `retire_count` average when samples exist.

Clear rate can include legacy rows because their ending ID is already stored. Retire average includes only rows with `retire_count >= 0`.

Mode aggregation is intentionally difficulty-focused. Time and battle-count pacing remain grouped by Loop2/Loop3+, because mixing Loop2's Normal/Hard route difference with the shared compressed Loop3+ route would make a mode pacing average ambiguous.

### UI presentation

Config history begins with a `モード別（本編）` section when at least one non-tutorial run exists:

```text
Normal　クリア 2/3（67%） / Retire平均 0.5（計測n=2）
Hard　クリア 1/2（50%） / Retire平均 1.0（計測n=2）
```

If no Retire samples exist for a mode, show `Retire平均 —` rather than `0.0`. The existing Loop2/Loop3+ averages follow under `周回テンポ`, then the latest five runs.

Recent rows append ` / Retire N` only for records that contain the metric.

The ending detail adds the current run's Retire count to its current-run metrics. Its history footer includes only the current mode's clear/Retire aggregate plus the existing Loop pacing comparison, avoiding a wide two-mode line on smaller screens.

### Formatting and accessibility

- Use plain Japanese text and the existing autowrapped history label.
- Show both numerator/denominator and rounded percentage so small samples are not disguised by a percentage alone.
- Keep `Normal` and `Hard` names consistent with the New Game selector and saved-mode badge.

## Error handling and constraints

- Tutorial rows never affect Normal/Hard aggregates even though tutorial saves retain a future run-mode choice.
- Unknown legacy mode values continue to normalize through the existing save compatibility rule.
- Empty history keeps the existing explanatory message, updated to mention mode statistics.
- A mode with zero completed runs is omitted rather than shown as `0/0`.
- History remains capped at 100 rows.

## Test and verification plan

1. Extend save/history regression coverage for:
   - new Retire count round-trip;
   - legacy rows normalizing to unavailable rather than zero;
   - malformed negative Retire values staying unavailable;
   - tutorial exclusion;
   - clear-ID classification;
   - Normal and Hard aggregates remaining separate.
2. Extend the repeat-run/UI history check for:
   - mode clear fractions and percentages;
   - Retire sample counts and averages;
   - preservation of Loop2/Loop3+ averages;
   - current ending Retire display;
   - recent rows with and without Retire data.
3. Run focused history tests, `scripts/dev/check.sh`, UI phase smoke, headless scene load, `git diff --check`, and landscape Config/ending screenshot QA.

## Material tradeoffs

- This is local instrumentation, not a balance change. It gives evidence for the next numeric decision without changing the feel of either mode again immediately.
- Retire is a coarse pressure metric, but it is already meaningful to route outcomes and requires no new combat-state counter.
- Damage-taken telemetry would be more granular but would require new run-scoped accumulation across block, HP, healing, and reload boundaries. It is deferred until Retire/clear evidence proves insufficient.
