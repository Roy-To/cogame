# Data schema (MVP) for Godot / GDScript

## Effect target semantics
- target:"actor" => entity performing the effect
- target:"target" => primary target (player cards => selected enemy; enemy actions => player)
- target:"all_enemies" => all enemies
- target:"none" => no target

## Enemy formation

- Slots `0 / 1 / 2` are the front row (`left / center / right`).
- Slots `3 / 4` are the back row (`left / right`).
- Encounter templates may contain at most three `front` slots and two `back` slots. `middle` is not supported.
- Back-row targeting requires `can_target_back_row:true` (or a `back_enemy` / `all_enemies` target) while a front enemy remains alive.
- Runtime promotes surviving back enemies to the front row as soon as the front row is empty.

## Effect ops (MVP)
hp_damage, hp_heal, block_add, draw, energy_add,
status_add, status_remove,
card_add, card_upgrade, hand_discard_random,
mp_add, pressure_add, st_add, st_sub, flag_add,
buff_add, queue_backflow_roll.

- `pressure_add` adds backflow pressure. Runtime converts it into the internal `st` value（表示名：逆流値）.
- During combat, `battle.after_combat_effects` holds the memory costs until victory, defeat or escape. Any rolls they generate count toward `backflow_total_count` immediately and use the run's `pending_backflow_count` for the next battle. The separate `battle.pending_backflow_count` holds only current combat rolls. A completed run has no pending rolls.
- `buff_add` with `buff_id:"offense"` or `buff_id:"defense"` stores its stack value in `meta.amount`; these stack values decay by 1 at that side's turn end.

## Conditions (MVP)
stat_cmp, flag_has, flag_not, chance, any, all.

## Specials used by bosses
pursuit_on_many_cards, task_deadline, corridor_loop, card_locking,
reflect_charge, final_blank_each_turn, final_door_check, fiction_cleanse.

## Memory choices
`data/memory_choices.json` defines the shared boss memory choice data.

- `defaults.choices`: base `seal / touch / write` labels, subtext, effects, and flavor lines.
- `days.<day>.variants.first_loop`: tutorial-loop prompt text and choice wording.
- `days.<day>.variants.loop_2_plus`: Loop 2+ prompt text and choice wording.
- Each variant contains `prompt_lines` and `choices.<choice_id>` overrides such as `label`, `subtext`, and `response_lines`.

Supported effect keys are `st`, `mp`, `touch`, and `distortion`.

## Reading
The `book` day action is handled by runtime state rather than a normal one-shot flag event.

- `book_progress`: per-book progress for `book_sleep`, `book_key`, and `book_mirror`.
- `current_book_id` / `current_book_progress`: last selected book, kept for summary and legacy save migration.
- `completed_books`: books completed this run.
- Each book action opens the book choice event; the player can choose any unfinished book each time.
- Each read grants `MP +2`; the second read applies the book completion reward.
- `book_key` completion sets `run_book_key_complete`, which is required for TRUE route checks.

## Fixed Day/Night Events
`data/fixed_day_night_events.json` is the fixed event catalog.

- Top level: `{ "version": 1, "events": [] }`.
- Each event is filtered by `day`, `slot` (`day` or `night`), and `trigger` (`day_intro` or `night_intro`).
- Runtime selects one event by highest `priority`, then resolves `variants.first_loop` or `variants.loop_2_plus`.
- Fixed events are marked seen by event id and normally carry no numeric effects.

## Relic Pools and Treasure Nodes

- Non-boss relics may use `pool:"elite"`, `pool:"shop"`, or `pool:"shared"`; all three values participate in shop, elite, and treasure rewards.
- `pool:"shared"` is used by new relics that have no legacy source identity.
- `CHEST` is appended by runtime after the existing Day 1 / 3 / 5 night route. It resolves as a `treasure` node and opens a mandatory three-relic choice.
- Reward source IDs `shop`, `elite`, `treasure_day1`, `treasure_day3`, and `treasure_day5` select their own rarity policy.

## Ending Routes
Routes are checked when Day6 ends. MP is not an ending condition.

- TRUE: `retire_count <= 1`, `touch_count >= 2`, `distortion <= 5`, `backflow_total_count <= 7`, and `run_book_key_complete`. Unlocks Day7 and the TRUE final battle.
- Fiction: `retire_count <= 3`, `distortion >= 10`, and `backflow_total_count <= 24`. Unlocks Day7 and the FICTION final battle.
- NORMAL: `retire_count <= 2`, `distortion <= 9`, and `backflow_total_count <= 14`. Resolves immediately after Day6 with no final battle.
- SECRET: all three books completed, `distortion >= 12`, and `backflow_total_count >= 25`. Resolves immediately after Day6 as `ed_secret_margin` and takes priority over Backflow failure.
- Otherwise, `backflow_total_count >= 25` resolves to `ed_bad2`. These Backflow thresholds are provisional balance values.
- The first loop resolves to `ed_hospital` after Day6. `retire_count >= 3` with distortion below 10 still resolves to `ed_bad1` during the run.
- Each `data/ending_texts.json` entry requires `title`, `result_label`, `result_reason`, and `text_file`. Result labels explain clear/failure classification without changing stable ending IDs.

## Save Format
Slot saves are normalized to:

- `version`: save schema version.
- `slot_id`: slot number.
- `profile`: cross-run data.
  - `loop_index`: internal current-run ordinal used for first-loop and later-loop rules. This is not the completed-loop counter shown in the UI.
  - `persistent_memory_flags`: memory flags carried outside the active run.
  - `tutorial_cleared`: true after `ed_hospital` is reached through the tutorial route.
  - `tutorial_unlocked`: true when the player manually unlocks the main game before completing the tutorial. This does not count as a tutorial clear.
  - `seen_endings`: unique ending IDs reached by this profile.
  - `statistics`: aggregate ending counters.
- `run`: current run state, including reading progress, memory choices, route lock, ending fields, and `tutorial_mode`. `tutorial_mode` can enable first-loop tutorial rules without resetting `loop_index`.
- `meta`: slot summary fields used by title/load UI. `completed_loops` is derived from `profile.statistics.total_runs` and only increases when an ending is reached. `display_loop` is the active loop number, so the tutorial starts at Loop 1 and the next number is shown only after the preceding ending is reached.

## Settings Format

`user://settings.json` is independent from save slots. It contains:

- `version`: settings schema version.
- `master_volume`, `bgm_volume`, `se_volume`: percentages from 0 to 100.
- `fullscreen`: window mode flag.
- `window_size`: one of the supported landscape (`1280x720`, `1600x900`, `1920x1080`) or portrait (`540x960`, `720x1280`, `900x1600`) sizes.
- `animation_speed`: `0.75` slow, `1.0` standard, `1.5` fast, `2.0` fastest, or `0.0` no animation.
- `text_scale`: `1.0`, `1.15`, or `1.3`.
- `high_contrast`: enables stronger text outlines and background separation.
- `reduced_motion`: suppresses ambient movement, combat flashes, lunges, fragments, and screen shake without changing gameplay.
- `repeat_run_assist`: shortens eligible previously read events from Loop 3 onward.

Legacy saves with top-level `loop_index`, `persistent_memory_flags`, and `state` are migrated at load time. Legacy `ap` fields are ignored.

### Profile Statistics
`profile.statistics` is normalized with these integer keys:

- `total_runs` (completed loops; incremented when an ending is reached)
- `hospital_clear_count`
- `true_clear_count`
- `normal_clear_count`
- `fiction_clear_count`
- `bad_count`
