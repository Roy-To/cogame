extends RefCounted

var _host_ref: WeakRef
var host:
	get:
		return _host_ref.get_ref()

func _init(run_director) -> void:
	_host_ref = weakref(run_director)

func apply_relic_battle_start_effects() -> void:
	for relic_id_variant in host.state.relics:
		var relic = host.data.get_relic(str(relic_id_variant))
		for status_variant in host._ensure_array(host._ensure_dict(relic.get("passive", {})).get("battle_start_enemy_statuses", [])):
			var status = host._ensure_dict(status_variant)
			host.battle_effects.add_status("enemy", str(status.get("status", "")), int(status.get("stacks", 1)))
			host.state.log_event("レリック効果で敵に %s +%d。" % [str(status.get("status", "status")), int(status.get("stacks", 1))])

func apply_relic_turn_start_effects() -> void:
	var roll_block = 0
	for relic_id_variant in host.state.relics:
		var passive = host._ensure_dict(host.data.get_relic(str(relic_id_variant)).get("passive", {}))
		var roll_amount = int(passive.get("turn_start_block_roll_amount", 0))
		var roll_chance = float(passive.get("turn_start_block_roll_chance", 0.0))
		if roll_amount > 0 and roll_chance > 0.0 and host.rng.randf() <= roll_chance:
			roll_block += roll_amount
	var poke_damage = relic_bonus_total("turn_start_enemy_damage") + relic_bonus_total("turn_start_random_enemy_damage")
	if poke_damage > 0 and host.state.phase == "battle":
		host.state.log_event("レリック効果が先に走る。")
		host.battle_effects.deal_damage("player", "enemy", poke_damage, 1)
		if host.state.phase != "battle":
			return
	if roll_block > 0:
		host.battle_effects.change_block("player", roll_block)
		host.state.log_event("レリック効果で Block +%d。" % roll_block)

func apply_relic_hand_cost_adjustments() -> void:
	var reduce_count = relic_bonus_total("turn_start_random_hand_cost_down")
	if reduce_count <= 0 or host.state.phase != "battle":
		return
	var hand = host._ensure_array(host._battle().get("hand", []))
	var candidates = []
	for i in range(hand.size()):
		if int(host._ensure_dict(hand[i]).get("cost", -1)) > 0:
			candidates.append(i)
	while reduce_count > 0 and not candidates.is_empty():
		var pick = host.rng.randi_range(0, candidates.size() - 1)
		var index = int(candidates[pick])
		candidates.remove_at(pick)
		var card = host._ensure_dict(hand[index]).duplicate(true)
		card["cost"] = maxi(0, int(card.get("cost", 0)) - 1)
		hand[index] = card
		reduce_count -= 1
		host.state.log_event("レリック効果で『%s』のコストが 1 下がった。" % str(card.get("name", "カード")))
	host._battle()["hand"] = hand

func apply_relic_battle_end_effects(include_win_effects: bool = false) -> void:
	var heal_amount = relic_bonus_total("battle_end_heal_add")
	var mp_amount = relic_bonus_total("battle_end_mp_add")
	if include_win_effects:
		mp_amount += relic_bonus_total("battle_win_mp_add")
	if heal_amount > 0:
		host.state.hp = mini(host.state.max_hp, host.state.hp + heal_amount)
		host.state.log_event("レリック効果で HP +%d。" % heal_amount)
	if mp_amount != 0:
		host.state.mp += mp_amount
		host.state.log_event("レリック効果で MP %s%d。" % ["+" if mp_amount >= 0 else "", mp_amount])

func clear_leftover_energy() -> void:
	var battle = host._battle()
	var remaining_energy = maxi(0, int(battle.get("energy", 0)))
	var carry_limit = power_total("carry_energy")
	var carried_energy = 0
	if carry_limit > 0:
		carried_energy = mini(carry_limit, remaining_energy)
		battle["carried_energy"] = carried_energy
	battle["energy"] = 0
	var discarded_energy = maxi(0, remaining_energy - carried_energy)
	if discarded_energy > 0:
		var st_gain = discarded_energy * clampi(host.state.day, 1, 7)
		host.state.log_event("未使用エナジー %d。逆流値 +%d。" % [discarded_energy, st_gain])
		host.backflow_service.change_st(st_gain)

func _active_powers() -> Array:
	return host._ensure_array(host._battle().get("active_powers", []))

func has_active_power(card_id: String) -> bool:
	for card_variant in _active_powers():
		var card = host._ensure_dict(card_variant)
		if str(card.get("base_id", card.get("id", ""))) == card_id:
			return true
	return false

func activate_power(card: Dictionary) -> void:
	var powers = _active_powers()
	powers.append(host.battle_specials.sanitize_battle_card(card))
	host._battle()["active_powers"] = powers
	host.state.log_event("パワー『%s』がこの戦闘中発動。" % str(card.get("name", "パワー")))
	var power = host._ensure_dict(card.get("power", {}))
	host._battle()["energy"] = int(host._battle().get("energy", 0)) + int(power.get("on_activate_energy", 0))
	host._draw_cards(int(power.get("on_activate_draw", 0)))

func power_total(key: String) -> int:
	var total = 0
	for card_variant in _active_powers():
		total += int(host._ensure_dict(host._ensure_dict(card_variant).get("power", {})).get(key, 0))
	return total

func power_attack_damage_add(card: Dictionary, effect: Dictionary) -> int:
	var total = 0
	if int(host._battle().get("attacks_played_this_turn", 0)) == 1:
		total += power_total("first_attack_damage_add")
	if str(effect.get("target", "")) == "back_enemy" or bool(card.get("can_target_back_row", false)):
		total += power_total("backline_damage_add")
	return total

func power_skill_block_add() -> int:
	return power_total("first_skill_block_add") if int(host._battle().get("skills_played_this_turn", 0)) == 1 else 0

func power_vulnerable_duration_add() -> int:
	var flags = host._ensure_dict(host._battle().get("power_turn_flags", {}))
	var limit = maxi(0, power_total("vulnerable_bonus_uses"))
	var used = int(flags.get("vulnerable_bonus_used", 0))
	if used >= limit:
		return 0
	flags["vulnerable_bonus_used"] = used + 1
	host._battle()["power_turn_flags"] = flags
	return power_total("vulnerable_duration_add")

func handle_power_turn_start(pre_draw_hand_size: int = -1) -> void:
	var extra_draw = power_total("turn_start_draw")
	var threshold = power_total("low_hand_threshold")
	var hand_size = pre_draw_hand_size if pre_draw_hand_size >= 0 else host._ensure_array(host._battle().get("hand", [])).size()
	if threshold > 0 and hand_size <= threshold:
		extra_draw += power_total("low_hand_draw")
	if extra_draw > 0:
		host._draw_cards(extra_draw)

func handle_power_card_played(card: Dictionary) -> void:
	var flags = host._ensure_dict(host._battle().get("power_turn_flags", {}))
	var cadence = power_total("card_cadence")
	if cadence > 0 and int(host._battle().get("played_this_turn", 0)) % cadence == 0:
		host._draw_cards(power_total("card_cadence_draw"))
	var skill_cadence = power_total("skill_cadence")
	if str(card.get("type", "")) == "skill" and skill_cadence > 0 and int(host._battle().get("skills_played_this_turn", 0)) % skill_cadence == 0:
		if power_total("skill_cadence_unlimited") > 0 or not bool(flags.get("skill_cadence_used", false)):
			host._draw_cards(power_total("skill_cadence_draw"))
			flags["skill_cadence_used"] = true
	var block_cadence = power_total("card_block_cadence")
	if block_cadence > 0 and int(host._battle().get("played_this_turn", 0)) >= block_cadence and not bool(flags.get("card_block_used", false)):
		host.battle_effects.change_block("player", power_total("card_block_amount"))
		flags["card_block_used"] = true
	host._battle()["power_turn_flags"] = flags
	if ["attack", "skill"].has(str(card.get("type", ""))) and int(card.get("cost", 0)) == 1 and power_total("repeat_first_one_cost") > 0 and not bool(flags.get("repeat_used", false)):
		flags["repeat_used"] = true
		host._battle()["power_turn_flags"] = flags
		host.state.log_event("『%s』がパワーで反復。" % str(card.get("name", "カード")))
		host.battle_effects.apply_battle_effects(host._ensure_array(card.get("effects", [])), "player", "enemy", card)

func handle_power_enemy_defeated() -> void:
	var weak = power_total("enemy_defeat_all_weak")
	if weak <= 0:
		return
	for index_variant in host._living_enemy_indices():
		if host._set_current_enemy_index(int(index_variant)):
			host.battle_effects.add_status("enemy", "weak", weak)
	host._sync_enemy_mirror_from_current()

func handle_power_player_damaged() -> void:
	var flags = host._ensure_dict(host._battle().get("power_turn_flags", {}))
	if not bool(flags.get("damage_response_used", false)):
		flags["damage_response_used"] = true
		host._battle()["power_turn_flags"] = flags
		var block = power_total("first_hp_damage_block")
		if block > 0:
			host.battle_effects.change_block("player", block)
	if not bool(host._battle().get("survival_power_used", false)) and host.state.hp * 2 <= host.state.max_hp:
		var survival_block = power_total("low_hp_once_block")
		if survival_block > 0:
			host.battle_effects.change_block("player", survival_block)
			host._draw_cards(power_total("low_hp_once_draw"))
			host._battle()["survival_power_used"] = true
	host._battle()["power_turn_flags"] = flags

func active_power_summary() -> String:
	var names = []
	for card_variant in _active_powers():
		names.append(str(host._ensure_dict(card_variant).get("name", "パワー")))
	return "なし" if names.is_empty() else ", ".join(names)

func apply_relic_power_play_effects() -> void:
	var battle = host._battle()
	var first = not bool(battle.get("relic_power_played", false))
	battle["relic_power_played"] = true
	var block = relic_bonus_total("power_play_block_add")
	var draw = 0
	if first:
		block += relic_bonus_total("first_power_play_block_add")
		draw += relic_bonus_total("first_power_play_draw_add")
	if block > 0:
		host.battle_effects.change_block("player", block)
	if draw > 0:
		host._draw_cards(draw)
	var damage = relic_bonus_total("power_play_enemy_damage")
	if damage > 0 and not host._living_enemy_indices().is_empty():
		host.battle_effects.deal_damage("player", "enemy", damage, 1)
	var heal = relic_bonus_total("power_play_heal_add")
	if heal > 0:
		host.battle_effects.heal_side("player", heal)

func handle_enemy_power_reactions() -> void:
	var selected = int(host._battle().get("selected_enemy_index", 0))
	for index_variant in host._living_enemy_indices():
		var index = int(index_variant)
		var enemies = host._ensure_array(host._battle().get("enemies", []))
		var enemy_state = host._ensure_dict(enemies[index])
		var enemy_data = host._ensure_dict(enemy_state.get("data", {}))
		for special_variant in host._ensure_array(enemy_data.get("specials", [])):
			var special = host._ensure_dict(special_variant)
			if str(special.get("id", "")) != "power_reaction":
				continue
			if not host._set_current_enemy_index(index):
				continue
			var block = int(special.get("block", 0))
			var pursuit = int(special.get("pursuit", 0))
			if block > 0:
				host.battle_effects.change_block("enemy", block)
			if pursuit > 0:
				host.battle_effects.add_status("enemy", "pursuit", pursuit)
			var sedate = int(special.get("player_sedate", 0))
			if sedate > 0:
				host.battle_effects.add_status("player", "sedate", sedate)
			host.state.log_event("%s がパワーの発動に反応した。" % host._enemy_display_name(host._current_enemy_state()))
	if host._living_enemy_indices().has(selected):
		host._set_current_enemy_index(selected)
	else:
		var living = host._living_enemy_indices()
		if not living.is_empty():
			host._set_current_enemy_index(int(living[0]))

func relic_bonus_total(key: String) -> int:
	var total = 0
	for relic_id_variant in host.state.relics:
		var relic = host.data.get_relic(str(relic_id_variant))
		var passive = host._ensure_dict(relic.get("passive", {}))
		total += int(passive.get(key, 0))
	return total

func relic_bonus_float_total(key: String) -> float:
	var total = 0.0
	for relic_id_variant in host.state.relics:
		var relic = host.data.get_relic(str(relic_id_variant))
		var passive = host._ensure_dict(relic.get("passive", {}))
		total += float(passive.get(key, 0.0))
	return total
