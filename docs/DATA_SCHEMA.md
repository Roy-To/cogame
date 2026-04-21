# Data schema (MVP) for Godot / GDScript

## Effect target semantics
- target:"actor" => entity performing the effect
- target:"target" => primary target (player cards => selected enemy; enemy actions => player)
- target:"all_enemies" => all enemies
- target:"none" => no target

## Effect ops (MVP)
hp_damage, hp_heal, block_add, draw, energy_add,
status_add, status_remove,
card_add, card_upgrade, hand_discard_random,
mp_add, pressure_add, st_add, st_sub, flag_add,
buff_add, queue_backflow_roll.

- `pressure_add` adds backflow pressure. Runtime converts it into `ST`.

## Conditions (MVP)
stat_cmp, flag_has, flag_not, chance, any, all.

## Specials used by bosses
pursuit_on_many_cards, task_deadline, corridor_loop, card_locking,
reflect_charge, final_blank_each_turn, final_door_check, fiction_cleanse.

## Memory choices
`data/memory_choices.json` defines the shared boss memory choice data.

- `defaults.choices`: base `seal / touch / write` labels, subtext, effects, and flavor lines.
- `days.<day>.prompt_lines`: Day-specific prompt text shown before choosing.
- `days.<day>.choices.<choice_id>`: Day-specific overrides such as `subtext` and `response_lines`.

Supported effect keys are `st`, `mp`, `touch`, and `distortion`.

## Reading
The `book` day action is handled by runtime state rather than a normal one-shot flag event.

- `book_progress`: per-book progress for `book_sleep`, `book_key`, and `book_mirror`.
- `current_book_id` / `current_book_progress`: last selected book, kept for summary and legacy save migration.
- `completed_books`: books completed this run.
- Each book action opens the book choice event; the player can choose any unfinished book each time.
- Each read grants `MP +2`; the third read applies the book completion reward.
- `book_key` completion sets `run_book_key_complete`, which is required for TRUE route checks.

## Fixed Day/Night Events
`data/fixed_day_night_events.json` is the fixed event catalog.

- Top level: `{ "version": 1, "events": [] }`.
- Each event is filtered by `day`, `slot` (`day` or `night`), and `trigger` (`day_intro` or `night_intro`).
- Runtime selects one event by highest `priority`, then resolves `variants.first_loop` or `variants.loop_2_plus`.
- Fixed events are marked seen by event id and normally carry no numeric effects.

## Ending Routes
Day7 route checks use retained MP and run state:

- TRUE: `retire_count == 0`, `touch_count >= 2`, `distortion <= 5`, `mp >= 90`, and `run_book_key_complete`.
- Fiction: `retire_count <= 2`, `distortion >= 10`, and `mp >= 55`.
- NORMAL: `retire_count <= 2`, `distortion <= 9`, and `mp >= 45`.
- `retire_count >= 3` resolves to `ed_bad1`; otherwise unmet Day7 conditions resolve to `ed_bad2`.

## Save Format
Slot saves are normalized to:

- `version`: save schema version.
- `slot_id`: slot number.
- `profile`: cross-run data.
  - `loop_index`: current loop number.
  - `persistent_memory_flags`: memory flags carried outside the active run.
  - `tutorial_cleared`: true after `ed_hospital` is reached through the tutorial route.
  - `seen_endings`: unique ending IDs reached by this profile.
  - `statistics`: aggregate ending counters.
- `run`: current run state, including reading progress, memory choices, route lock, and ending fields.
- `meta`: slot summary fields used by title/load UI.

Legacy saves with top-level `loop_index`, `persistent_memory_flags`, and `state` are migrated at load time. Legacy `ap` fields are ignored.

### Profile Statistics
`profile.statistics` is normalized with these integer keys:

- `total_runs`
- `hospital_clear_count`
- `true_clear_count`
- `normal_clear_count`
- `fiction_clear_count`
- `bad_count`
