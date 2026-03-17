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
mp_add, bf_add, st_add, st_sub, flag_add,
buff_add, queue_backflow_roll.

- `bf_add` is kept as a legacy data op. Runtime converts it into backflow pressure, then into `ST`.

## Conditions (MVP)
stat_cmp, flag_has, flag_not, chance, any, all.

## Specials used by bosses
pursuit_on_many_cards, task_deadline, corridor_loop, card_locking,
reflect_charge, final_blank_each_turn, final_door_check.
