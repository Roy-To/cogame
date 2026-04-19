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
reflect_charge, final_blank_each_turn, final_door_check.

## Memory choices
`data/memory_choices.json` defines the shared boss memory choice data.

- `defaults.choices`: base `seal / touch / write` labels, subtext, effects, and flavor lines.
- `days.<day>.prompt_lines`: Day-specific prompt text shown before choosing.
- `days.<day>.choices.<choice_id>`: Day-specific overrides such as `subtext` and `response_lines`.

Supported effect keys are `st`, `mp`, `touch`, and `distortion`.
