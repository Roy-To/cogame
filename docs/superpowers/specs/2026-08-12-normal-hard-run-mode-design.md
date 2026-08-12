# Normal / Hard Run Mode Design

## Problem and intended outcome

The first main run currently uses the longest route policy: Loop 2 inserts one extra `?` column into every night. The five-seed tempo report averages about 662 simulation steps and 19.2 battles, while the existing repeat-run route averages about 467 steps and 13 battles. The game has enough content for replayability, but the first main run exposes too much of it at once.

New Game should let the player choose a named run mode:

- `Normal`: the recommended, faster main-game experience.
- `Hard`: the existing game behavior, retained as the longer baseline for now.

This pass should fully establish Normal's route policy, persistence, telemetry, and A/B verification. It should not attempt the later Hard-specific enemy or economy balance pass.

## Current behavior and relevant code paths

- `scripts/main.gd` starts New Game directly from `_start_single_new_game()` and `_start_slot_with_tutorial()`.
- `scripts/core/run_director.gd` owns new-run creation and route token selection.
- Main Loop 2 calls `_extended_night_tokens()`, inserting one `?` column per night.
- Loop 3+ calls `_repeat_run_night_tokens()`, removing at most one repeated `C` column per night and granting the skipped common-battle MP through `_apply_repeat_run_route_credit()`.
- `scripts/core/run_state.gd` serializes all run-scoped fields.
- `scripts/core/save_manager.gd` normalizes old saves and builds title metadata and run-history entries.
- `scripts/dev/spec_regression.gd`, `repeat_run_tempo_check.gd`, and `repeat_run_tempo_report.sh` cover route lengths, persistence, title UI-adjacent behavior, and seed-based tempo.

## Scope

1. Add a run-scoped mode ID with valid values `normal` and `hard`.
2. Show a mode-selection panel whenever New Game is chosen.
3. Make Normal the visually recommended/default choice and explain both choices in Japanese.
4. Preserve the existing tutorial decision policy. A tutorial run stores the selected mode but keeps tutorial routing and tutorial combat rules; the mode affects main-game routing.
5. Persist the selected mode through Continue, save normalization, title metadata, and completed-run history.
6. Apply the Normal route policy to non-tutorial runs:
   - Loop 2 uses the base `day_schedule.json` night tokens, without the seven `_extended_night_tokens()` insertions.
   - Loop 3+ keeps the existing repeat-run compact route and MP credit behavior.
7. Keep Hard's current route policy unchanged in this pass:
   - Loop 2 uses the current extended route.
   - Loop 3+ keeps the existing repeat-run compact route and MP credit behavior.
8. Add a same-seed Normal/Hard report for steps, battles, battle kinds, ending, final MP, deck size, and relic count.

## Non-goals

- No enemy HP, damage, AI, boss, card, relic, shop-price, or ending-condition changes.
- No additional card-reward throttling in this first Normal pass.
- No change to the seven-day story structure, two daytime actions, bosses, treasures, fixed events, or memory choices.
- No final Hard-specific difficulty tuning yet.
- No change to Config's repeat-event assistance behavior.

## Proposed design

### Mode ownership and compatibility

`RunState` owns `run_mode`, because mode is selected for each New Game and must not silently change on Continue. `reset()` accepts a sanitized mode value; `to_dict()` and `from_dict()` round-trip it.

New runs default to `normal` only when no explicit mode is supplied. Old and currently active saves that lack the field normalize to `hard`, preserving the exact route behavior under which they were created. This compatibility default is applied at load/normalization boundaries, not by rewriting unrelated profile progress.

Completed run history and title save metadata record `run_mode` so Normal/Hard A/B data remains attributable. Existing history rows without the field normalize to `hard` because they were produced under the old route policy.

### New Game UI

Pressing New Game opens a dedicated panel instead of immediately replacing the run. The panel contains:

- `Normal（推奨）`: “テンポ重視。物語・ボス・宝箱を維持し、夜のルートを短くします。”
- `Hard`: “現行のフルルート。より多くの戦闘・イベント・報酬を巡ります。”
- Cancel, which returns to the title without changing or saving the current run.

Only confirming a mode starts/replaces the run. Continue never shows the panel and always restores the saved mode. The existing automatic tutorial policy remains downstream of the confirmed selection.

### Route behavior

`night_template_tokens()` chooses route shaping from both tutorial state and `run_mode`:

- Tutorial: unchanged tutorial/base route.
- Normal Loop 2: base tokens.
- Hard Loop 2: extended tokens (current behavior).
- Loop 3+: existing repeat-run compact tokens for both modes in this pass.

The first Normal pass intentionally removes only the extra seven `?` columns. It does not also remove common columns from Loop 2, because stacking both reductions before measuring would make it harder to isolate the economy and route effects.

Normal receives no synthetic MP credit for removed `?` columns. Those columns are branching opportunities rather than guaranteed common battles, and existing final-state reports show substantial MP headroom. The A/B report will identify whether later compensation is needed.

### Telemetry and presentation

Save summaries include `Normal` or `Hard` alongside Loop/Day. Ending details and recent run history include the mode label. Aggregate Loop2/Loop3+ comparison remains for compatibility; the new A/B script supplies the mode-specific engineering comparison for this pass.

## Error handling and constraints

- Unknown mode strings sanitize to `normal` for explicit new-run requests and to `hard` for legacy load compatibility.
- Canceling the mode panel must not delete, overwrite, or mutate an existing run.
- Continue must not accept a new mode argument or rebuild an already-started route.
- An unvisited loaded night map may be rebuilt only under its saved mode, following the existing safe rebuild rule.
- Tutorial replay preserves the selected new-run mode but tutorial route rules continue to take precedence.

## Test and verification plan

1. Add regression coverage for:
   - Normal and Hard mode round-trip in `RunState`.
   - Legacy payloads defaulting to Hard.
   - New explicit runs sanitizing/defaulting to Normal.
   - Normal Loop 2 route lengths versus Hard's current Loop 2 lengths.
   - Loop 3+ behavior remaining unchanged for both modes.
   - Tutorial routing taking precedence.
   - Run history and save metadata retaining the mode.
2. Add a focused UI check that New Game opens the mode panel, Cancel is non-mutating, mode confirmation starts the requested mode, and Continue restores it without prompting.
3. Add/run a same-seed Normal/Hard tempo report. Initial acceptance target for Normal:
   - fewer average steps and battles than Hard;
   - no worse than a 10 percentage-point clear-rate drop in the seed sample;
   - all three main routes remain reachable in targeted checks;
   - final MP/deck/relic state remains viable rather than merely matching Hard.
4. Run focused checks, the full `scripts/dev/check.sh`, a headless scene load, and `git diff --check`.
5. Capture the title mode-selection panel in landscape layout and verify text/button fit.

## Implementation result

- Implemented on 2026-08-13 with Normal as the recommended New Game selection and Hard as the compatibility/full-route baseline.
- Same-seed five-run comparison (`101 202 303 404 505`):
  - Normal: 579.6 average steps, 17.2 battles, 12.4 common battles, 100% clear, 145.4 final MP, 30.8 cards, 8.8 relics.
  - Hard: 661.8 average steps, 19.2 battles, 14.2 common battles, 100% clear, 171.0 final MP, 32.2 cards, 9.0 relics.
  - Normal reduction: 12.4% steps, 10.4% battles, 12.7% common battles.
- Normal route-targeted checks reached and cleared NORMAL, TRUE, and FICTION for seeds `101 202 303`.
- `scripts/dev/check.sh`, UI phase smoke, headless scene load, `git diff --check`, and pixel landscape QA passed. Pixel QA captured 30 screenshots including the new run-mode panel.
