# Correctness Hardening Design

## Problem and intended outcome

The existing regression suite passes, but inspection found several correctness bugs that are not covered by it. This batch should prevent save-data loss, make card and curse behavior match their descriptions, and finish the in-progress Web image routing without widening into balance changes or broad refactoring.

## Current behavior and relevant code paths

1. `scripts/core/save_manager.gd` treats a slot as present when its files exist, even if both the primary and backup JSON are unreadable. The title UI can therefore offer Continue, and `RunDirector.setup()` can fall back to a new run and save over the corrupt slot.
2. `data/cards_expansion.json` uses `amount` for `skl_shake_off`'s `status_remove` effects. `scripts/core/run_director.gd` reads `stacks`, so the missing value defaults to full removal instead of removing one or two stacks.
3. `data/curses.json` describes `curse_gaze` as increasing enemy damage by 5% while discarded. The multiplier is currently applied only to bonus damage, so ordinary attacks with no bonus are unchanged.
4. The current uncommitted Web work maps every `res://assets/generated/*.png` runtime request to `assets_web/generated/*.webp`, but `scripts/dev/build_web_assets.mjs` generates only three such files. Title backgrounds and other generated assets can therefore resolve to missing files in Web exports.

## Scope

- Make corrupt save slots explicit and non-continuable without overwriting either corrupt file.
- Correct `skl_shake_off` data to use the runtime's `stacks` contract.
- Apply the `curse_gaze` multiplier to the complete enemy attack amount at the correct stage.
- Limit Web generated-image remapping to generated WebP files that actually exist, falling back to the original resource otherwise; add focused coverage for the routing behavior.
- Add regression tests for all four cases and run the existing focused and full checks.
- Correct the low-risk `docs/DATA_SCHEMA.md` statement that books complete on the third read; runtime and data use two reads.

## Non-goals

- No card, enemy, boss, or economy balance changes.
- No save-format migration beyond detecting unreadable primary and backup files.
- No broad split of `scripts/main.gd` or `run_director.gd` in this batch.
- No cleanup of unrelated Godot resource-leak warnings unless a touched test introduces one.
- No changes to unrelated uncommitted marketing assets.

## Proposed design and alternatives

### Corrupt saves

Validate loadability when building a slot summary and expose a corrupt state rather than deriving Continue eligibility from file existence. Continue must be false for a corrupt slot. Starting a new game remains an explicit replacement action; merely opening the title or choosing Continue must not write over corrupt files. Prefer a small helper in `SaveManager` so UI and setup use one definition of a usable save.

Alternative rejected: silently treat corruption as an empty slot. That hides recovery information and keeps the overwrite risk.

### Card effect contract

Change the four `skl_shake_off` effect fields from `amount` to `stacks`. Add a behavior assertion that verifies remaining weak/vulnerable stacks for normal and upgraded cards.

Alternative rejected: teach `status_remove` to accept both names. Other status effects consistently use `stacks`; accepting both would preserve malformed data and weaken validation.

### Curse damage multiplier

Calculate the enemy attack's additive damage first, then apply the curse multiplier to the resulting attack amount before defensive mitigation. Preserve the existing formation multiplier order unless regression evidence shows a documented conflict. Test a fixed 20-damage attack with zero bonus and with `curse_gaze` present.

### Web generated images

Resolve the Web `.webp` candidate only if it exists; otherwise return the original generated path. This preserves current three-file optimization and keeps title backgrounds functional without converting the entire generated tree. Add a focused runtime-path check covering an optimized file and a fallback file.

Alternative rejected: convert every generated PNG. The generated tree is large and would materially expand build time and Web payload beyond the current change's apparent intent.

## Compatibility and error handling

- Existing valid primary and backup saves retain their current recovery behavior.
- Corrupt files remain untouched until the user explicitly chooses New Game or Delete.
- The data change does not alter save schema.
- Desktop image paths are unchanged; Web uses optimized images when present and bundled originals as fallback.

## Test and verification plan

1. Add regression coverage for corrupt primary and backup save files, summary state, and non-overwrite behavior.
2. Add card behavior coverage for normal/upgraded `skl_shake_off` residual stacks.
3. Add a fixed-damage curse test proving 20 becomes 21 without relying on fury or pursuit.
4. Add Web path-resolution coverage for both an existing generated WebP and an original-resource fallback.
5. Run `jq empty data/*.json`, focused Godot tests, `scripts/dev/check.sh`, and `scripts/dev/ui_phase_smoke.sh`.
6. Run `git diff --check` and inspect the final diff, preserving all pre-existing uncommitted changes.
