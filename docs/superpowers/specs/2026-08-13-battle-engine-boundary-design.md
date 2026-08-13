# Battle Engine Boundary

## Goal

Move the mutable combat command sequence out of `RunDirector` while preserving its
public API and every deterministic RNG call. This creates a safe extraction seam for
later effect, encounter, and ending services without rewriting combat state.

## Ownership

`BattleEngine` owns orchestration for:

- validating and playing a card;
- consuming energy and moving the card between battle zones;
- ending the player turn;
- executing each living enemy action and beginning the next player turn.

`RunDirector` remains the compatibility facade and owns state, RNG, effect helpers,
relic/power hooks, victory/defeat transitions, save behavior, and content lookup.
The engine receives the director for one command and never retains it.

## Determinism and compatibility

- `play_battle_card`, `end_battle_turn`, and `_execute_enemy_turn` remain callable.
- The extracted code preserves call order, early returns, log text, and RNG access.
- No save schema or battle dictionary key changes.
- A source boundary check prevents the moved card execution from drifting back into
  the director.

## Verification

- Battle engine boundary check.
- Deterministic replay/fuzz, effect, content behavior, and gameplay audit checks.
- Full simulation and screenshot regression before integration.
