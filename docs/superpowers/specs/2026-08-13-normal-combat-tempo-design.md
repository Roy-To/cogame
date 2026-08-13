# Normal Combat Tempo Design

## Problem and intended outcome

Normal already removes part of the Loop 2 night route, but route compression alone does not make every play style faster. A ten-seed same-seed comparison (`101 202 303 404 505 606 707 808 909 1001`) shows that balanced and optimal simulation profiles finish Normal with fewer steps, while the beginner profile takes more steps despite fighting fewer battles.

Normal should reliably feel like the brisk mode. The next pass should shorten individual Normal battles enough that a less efficient deck or card-playing pattern does not erase the route reduction, without removing more encounters, adding reward screens, or changing Hard.

## Current behavior and relevant code paths

- `scripts/core/run_director.gd::night_template_tokens()` gives Normal the shorter Loop 2 route.
- Enemy HP is initialized from encounter data in the battle setup path. Both modes currently use the same enemy HP.
- `data/run_config.json::run_modes` already owns mode-specific enemy outgoing damage and next-day recovery values.
- `scripts/dev/run_mode_tempo_report.sh` compares Normal and Hard using the same seeds, but currently omits the selected AI profile and Retire count from its report.
- `scripts/dev/simulate_run.gd` already emits battle count, total battle turns, ending, final build state, and Retire count.

Ten-seed baseline on 2026-08-13:

| Profile | Mode | Steps | Battles | Turns/battle | Clear | Final MP | Deck |
|---|---|---:|---:|---:|---:|---:|---:|
| Beginner | Normal | 994.4 | 16.8 | 12.62 | 100% | 138.7 | 30.9 |
| Beginner | Hard | 930.5 | 20.0 | 9.99 | 100% | 167.7 | 32.9 |
| Balanced | Normal | 654.1 | 17.9 | 7.56 | 100% | 173.8 | 31.1 |
| Balanced | Hard | 750.7 | 20.0 | 7.95 | 100% | 153.4 | 32.6 |
| Optimal | Normal | 585.9 | 17.3 | 7.09 | 100% | 154.2 | 30.9 |
| Optimal | Hard | 639.2 | 18.7 | 7.26 | 100% | 142.5 | 32.0 |

The beginner result is the failure signal: Normal has 16% fewer battles but 6.9% more total steps. Its final deck and MP are also lower because fewer encounters naturally provide fewer rewards.

## Scope

1. Add a data-driven enemy HP multiplier to the existing Normal/Hard mode configuration.
2. Set Normal enemy HP to `0.85` of authored HP, rounded up; keep Hard at `1.00`.
3. Apply the multiplier to non-tutorial battles when enemy instances are created.
4. Keep the authored enemy data and all Hard behavior unchanged.
5. Extend the same-seed report so its output identifies the AI profile and includes average Retire count.
6. Verify Normal across beginner, balanced, and optimal profiles using the same ten seeds.

## Non-goals

- No further route compression.
- No enemy damage, pattern, block, phase, reward, card, relic, MP, shop, rest, or ending-condition change.
- No extra Normal reward or synthetic compensation for removed nodes.
- No tutorial difficulty change.
- No Hard adjustment in this pass.
- No claim that simulation AI exactly represents human play time; it is a deterministic regression proxy.

## Proposed design

### Data model

Extend the existing mode entries in `data/run_config.json`:

```json
"normal": {
  "enemy_hp_multiplier": 0.85,
  "enemy_damage_multiplier": 1.0,
  "next_day_missing_hp_retain": 0.0
},
"hard": {
  "enemy_hp_multiplier": 1.0,
  "enemy_damage_multiplier": 1.1,
  "next_day_missing_hp_retain": 0.25
}
```

Use the existing mode-value resolver. Missing, malformed, or non-positive HP values fall back to `1.0`, preserving authored HP. This fallback differs from damage multipliers because zero enemy HP would make an encounter invalid.

### Enemy instance HP

At the single enemy-instance construction boundary, calculate:

```text
scaled_max_hp = max(1, ceil(authored_max_hp * enemy_hp_multiplier))
current_hp = scaled_max_hp
max_hp = scaled_max_hp
```

Apply the value only when the run is not the tutorial. Scaling the instance rather than the source dictionary keeps data immutable and ensures intent, phase, and reward definitions remain shared. `ceil` prevents low-HP enemies from receiving a disproportionate reduction and gives deterministic integer values.

Multi-enemy encounters, elites, bosses, and the Normal final mirror boss all use the same rule. The Normal final mirror's own dynamic configuration runs before instance scaling so its authored/dynamic identity remains intact. This consistency is preferable to explaining hidden encounter-class exceptions.

### Why HP rather than rewards or player damage

- More rewards would add decision screens and could increase total steps even while strengthening the deck.
- Synthetic MP/cards would change build economy and route outcomes beyond battle tempo.
- Player damage multiplication interacts with multi-hit rounding and status-derived damage at many call sites.
- Instance HP scaling has one boundary, visibly shortens battles, and does not make enemy attacks individually weaker.

### Engineering report

`run_mode_tempo_report.sh` should read the inherited `COGAME_SIM_AI_PROFILE`, print it as a column, capture the final `retire_count`, and include `avg_retires`. Its pass criteria remain same-seed comparisons, with a new beginner-specific requirement supplied by the verification command rather than silently treating only the default optimal profile as representative.

## Compatibility and constraints

- Existing Normal saves receive the new Normal HP rule on their next newly created encounter; an already active battle retains serialized enemy HP.
- Existing Hard and legacy-as-Hard saves remain at authored HP.
- Tutorial enemies remain at authored HP even when Hard or Normal is selected for the later main run.
- Save schema does not change.
- Enemy source JSON remains unchanged.
- Scaling must occur exactly once per spawned enemy and must not reapply after save/load.

## Test-first plan

1. Add focused regression coverage proving:
   - Normal non-tutorial enemy instances use `ceil(base * 0.85)`;
   - Hard and tutorial instances preserve authored HP;
   - malformed/missing/non-positive tuning falls back to `1.0`;
   - save/load of an active battle does not scale HP twice;
   - dynamic Normal final boss configuration is scaled exactly once.
2. Extend the report assertions for profile and Retire output.
3. Run the ten-seed same-seed report for beginner, balanced, and optimal profiles.
4. Acceptance criteria:
   - Normal stays within 10 percentage points of Hard clear rate in each deterministic set;
   - Normal has fewer total steps and fewer common battles than Hard for all three ten-seed profiles;
   - beginner Normal average steps improve by at least 8% from the `994.4` baseline;
   - battle-turn results remain visible for all three profiles, with total steps as the primary tempo gate;
   - average Retire does not increase;
   - Hard deterministic aggregate values remain unchanged apart from runtime noise and new report columns.
5. Run `scripts/dev/check.sh`, UI phase smoke, headless scene load, `git diff --check`, and the existing pixel QA.

## Material tradeoffs

- A 15% HP reduction is a real Normal difficulty reduction, not only a time-saving presentation change. That matches the intended distinction: Normal is the recommended brisk mode and Hard is the deliberate mode.
- Bosses are included for consistency, so Normal route targets may become easier. The ten-seed route checks guard reachability and clear behavior; later human playtest can decide whether a boss-only exception is desirable.
- The initial 10% reduction was measured first, but beginner Normal still averaged 939.1 steps versus Hard's 930.5 and therefore failed the brisk-mode target. The approved 15% value is the smallest tested follow-up that moved all three play profiles below Hard's step count.
- Total battle count remains visible but is not a hard pass/fail condition: route branching can exchange a common encounter for an elite and reverse a small sample's total count even though Normal's authored route and common-battle volume are lower. The automated gate therefore uses total steps and common battles.

## Verification result

Ten same-seed runs per AI profile with the 15% reduction produced:

| Profile | Normal steps | Hard steps | Reduction | Normal common | Hard common | Normal clear | Hard clear | Normal Retire | Hard Retire |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Beginner | 837.5 | 930.5 | 10.0% | 13.0 | 15.0 | 90% | 100% | 0.0 | 0.0 |
| Balanced | 605.1 | 750.7 | 19.4% | 12.6 | 15.2 | 100% | 100% | 0.0 | 0.1 |
| Optimal | 526.2 | 639.2 | 17.7% | 12.9 | 14.2 | 100% | 100% | 0.0 | 0.3 |

Beginner Normal improved 15.8% from its 994.4-step baseline. Its average turns per battle remained essentially flat (10.06 versus Hard 9.99), so the verified benefit is total-run tempo rather than a strict per-battle win for every AI profile.

The one non-clear beginner sample was seed `303`: it completed the Day 6 battles with Retire `0`, but Backflow `15` exceeded the Normal route limit by one and resolved to `ed_bad2`. This is a route-outcome variance signal rather than a combat defeat caused by the HP change.

The default three-seed CI comparison recorded Normal `544.33` versus Hard `621.33` steps (12.4% shorter), with both modes clearing 100%. Focused HP/fallback/save-load tests, the run-mode UI check, `scripts/dev/check.sh`, UI phase smoke, and 32-screen pixel landscape QA passed. The mode selection screenshot confirms the disclosed `敵HP-15%` copy fits its button.
