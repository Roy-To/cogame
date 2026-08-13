# Hard Mode Initial Balance Design

## Problem and intended outcome

`Normal` is now the recommended short run, while `Hard` retains the longer Loop 2 route. The current Hard difference is mostly volume: it adds battles and events, but those nodes also add cards, relics, and MP. In the current three-seed baseline both beginner and balanced simulation profiles clear Normal and Hard 100%, and the balanced profile takes nearly the same total simulation steps in both modes.

Hard should become the deliberate, high-pressure option without turning enemies into HP sponges or making each battle substantially longer. The first balance pass should make defense and recovery matter across a day while preserving the larger route and the deck-building rewards that justify a longer run.

## Current behavior and relevant code paths

- `scripts/core/run_director.gd::night_template_tokens()` gives Hard the extended Loop 2 route.
- `scripts/core/run_director.gd::_deal_damage()` centralizes outgoing enemy damage and already calls `_enemy_damage_multiplier()` after enemy attack bonuses and group multipliers.
- `scripts/core/run_director.gd::_start_new_day()` currently restores HP to maximum in every mode.
- `_handle_defeat()` restores HP before advancing the day and separately applies MP and Retire penalties.
- `data/run_config.json` owns player, shop, rest, and defeat tuning, but does not yet contain mode-specific combat tuning.
- The New Game mode panel currently describes Hard only as the existing full route.

## Scope

1. Add data-driven `normal` and `hard` balance entries to `data/run_config.json`.
2. Keep Normal combat and day recovery exactly as they are now.
3. For non-tutorial Hard runs, multiply damage dealt by enemies to the player by `1.10`.
4. For non-tutorial Hard runs, carry `25%` of missing HP into the next day instead of restoring all HP.
5. Keep Hard's existing extended Loop 2 route.
6. Explain Hard's two pressure rules in the New Game selection UI.
7. Add focused regression tests and same-seed simulation coverage for the modifiers.

## Non-goals

- No enemy max-HP increase, defense increase, extra phase, or AI-pattern change.
- No card, relic, MP reward, shop-price, rest-action, route, ending-condition, or defeat-penalty change.
- No Hard-only content or achievements in this pass.
- No modifier effect during the tutorial, even if the selected future main-run mode is Hard.
- No retroactive save migration beyond reading the already persisted `run_mode`.

## Proposed design

### Data model

Add a `run_modes` object to `data/run_config.json`:

```json
"run_modes": {
  "normal": {
    "enemy_damage_multiplier": 1.0,
    "next_day_missing_hp_retain": 0.0
  },
  "hard": {
    "enemy_damage_multiplier": 1.1,
    "next_day_missing_hp_retain": 0.25
  }
}
```

The director resolves mode tuning through a small helper. Missing objects or invalid values fall back to Normal-safe behavior (`1.0` damage and full recovery). Damage multipliers are clamped to at least `0.0`; retained missing-HP ratios are clamped to `0.0...1.0`.

This keeps the initial values reviewable and makes later telemetry-driven adjustment possible without scattering constants through combat code.

### Enemy damage

`_enemy_damage_multiplier()` continues to combine existing card/passive modifiers, then multiplies by the active run-mode value when all of these are true:

- `state.run_mode == "hard"`;
- the run is not the tutorial;
- the attacker is using the existing enemy damage path.

The final value is rounded at the existing single rounding point in `_deal_damage()`. Enemy intent text remains the base action description for this pass; the mode rule is disclosed before starting the run and applies consistently to all enemy attacks. Enemy HP is unchanged, so the player's required damage and expected battle length do not increase directly.

### Day-start recovery

At `_start_new_day()`, calculate missing HP before recovery:

```text
missing_hp = max_hp - current_hp
retained_missing_hp = ceil(missing_hp * retain_ratio)
new_hp = max_hp - retained_missing_hp
```

Normal uses a zero ratio and therefore remains a full heal. Hard uses `0.25`; for example, ending a night at 30/70 starts the next day at 60/70. `ceil` ensures that a real injury cannot disappear through fractional rounding. The result is clamped to `1...max_hp`.

Defeat behavior remains unchanged. A defeat already applies MP loss and Retire, so `_handle_defeat()` continues to restore HP before advancing rather than stacking the injury carry-over penalty on top of defeat penalties.

### Presentation

Update the mode selection copy to describe the actual decision:

- `Normal（推奨）`: short night route, standard enemy damage, full day-start recovery.
- `Hard`: full night route, stronger enemy attacks, and part of night damage carried into the next day.

Keep the button labels `Normal` and `Hard`, the existing recommendation styling, saved mode badge, ending display, and history display unchanged.

## Tradeoffs

- A 10% damage increase is intentionally modest. Because damage is integer-rounded it affects smaller attacks unevenly, but it avoids a broad enemy-data rewrite and combines meaningfully with repeated encounters.
- Injury carry-over creates run-level pressure without extending combat turns. It also makes daytime healing and defensive builds more valuable.
- Rewards remain unchanged. Hard's longer route should still support more elaborate builds; reducing rewards simultaneously would make it unclear whether failures come from combat pressure or a starved build economy.
- Intent previews do not recalculate every displayed number in this pass. The global rule is consistent and disclosed in mode selection, while rewriting all intent formatting would expand this balance change into a separate UI system change.

## Compatibility and constraints

- Existing Normal saves remain behaviorally unchanged.
- Existing Hard saves pick up the new Hard rules on continuation because mode is already run-scoped and persisted.
- Legacy saves without `run_mode` already normalize to Hard for route compatibility and therefore also receive Hard balance rules. This is deliberate: their preserved legacy route is the Hard route.
- Tutorial route and combat rules take precedence over the selected future mode.
- All modifier reads must tolerate absent or malformed configuration and fall back safely.

## Test and verification plan

1. Add regression coverage for:
   - Normal and tutorial damage multipliers remaining `1.0`;
   - Hard damage combining with existing passive multipliers;
   - Normal day start fully healing;
   - Hard day start retaining exactly 25% of missing HP with defined rounding;
   - defeat recovery remaining full before the next day;
   - malformed or missing mode tuning falling back safely.
2. Update the focused New Game mode UI check for the new Hard description.
3. Run same-seed Normal/Hard reports with balanced and beginner simulation profiles.
4. Initial acceptance criteria:
   - Normal deterministic outcomes and focused regression expectations remain unchanged;
   - Hard enemy HP and base encounter data remain unchanged;
   - Hard average battle count remains higher because of its route, but average turns per battle do not increase by more than 5% relative to the pre-change Hard baseline;
   - Hard remains clearable in targeted Normal, True, and Fiction route simulations;
   - the small seed sample is used as a regression signal, not as proof of final difficulty calibration.
5. Run `scripts/dev/check.sh`, UI phase smoke, headless scene load, `git diff --check`, and landscape pixel QA for the updated mode panel.

## Baseline before Hard modifiers

Three-seed report (`101 202 303`) on 2026-08-13:

- Beginner profile:
  - Normal: 913.33 steps, 16.00 battles, 100% clear, 144.67 final MP.
  - Hard: 800.67 steps, 19.33 battles, 100% clear, 159.67 final MP.
- Balanced profile:
  - Normal: 637.67 steps, 17.67 battles, 100% clear, 169.00 final MP.
  - Hard: 635.00 steps, 18.67 battles, 100% clear, 142.67 final MP.

The result supports adding pressure through damage and recovery rather than adding further route length or enemy HP.

## Implementation result

- Implemented the approved data-driven values: Hard enemy outgoing damage `1.10` and next-day missing-HP retention `0.25`; Normal remains `1.0` and `0.0`.
- Tutorial runs ignore both Hard modifiers. Defeat recovery remains full before day advancement.
- Updated New Game buttons and tooltips so both mouse and touch users can read the mode differences before selection.
- Extended the Normal/Hard report with battle-weighted average turns per battle.
- Same-seed optimal report (`101 202 303`):
  - Normal: 581.00 steps, 17.33 battles, 6.77 turns per battle, 100% clear.
  - Hard: 621.33 steps, 17.67 battles, 7.32 turns per battle, 100% clear.
- The matching pre-change Hard baseline was 7.02 battle-weighted turns per battle. Tuned Hard is 4.3% higher, within the 5% battle-length limit.
- Beginner and balanced profiles both cleared all three same-seed runs in each mode. Hard route smoke cleared Normal, True, and Fiction targets.
- `scripts/dev/check.sh`, UI phase smoke, focused run-mode checks, and pixel landscape QA passed. Pixel QA captured 30 screenshots, and the visible modifier copy fit the landscape mode panel.
