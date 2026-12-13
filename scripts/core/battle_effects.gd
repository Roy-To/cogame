extends RefCounted

const CardText = preload("res://scripts/core/card_text.gd")

var _host_ref: WeakRef
var host:
	get:
		return _host_ref.get_ref()

func _init(run_director) -> void:
	_host_ref = weakref(run_director)

func apply_enemy_action(action_id: String, action_data: Dictionary) -> String:
	var enemy_name = host._enemy_display_name(host._current_enemy_state())
	if action_id.is_empty():
		host.state.log_event("%s は様子を見ている。" % enemy_name)
		return "待機"
	var base = host._intent_text_for_action(action_id, action_data)
	host.state.log_event("%s の行動（基本値）: %s" % [enemy_name, base])
	apply_battle_effects(host._ensure_array(action_data.get("effects", [])), "enemy", "player")
	if host.state.phase == "battle":
		host._apply_enemy_action_specials(action_id)
	return base

func apply_battle_effects(effects: Array, actor_side: String, default_target_side: String, card: Dictionary = {}) -> void:
	for effect_variant in effects:
		apply_battle_effect(host._ensure_dict(effect_variant), actor_side, default_target_side, card)
		if host.state.phase != "battle":
			return

func apply_battle_effect(effect: Dictionary, actor_side: String, default_target_side: String, card: Dictionary = {}) -> void:
	var op = str(effect.get("op", ""))
	# Expand only effects that act on a combatant. Draw, energy, and other
	# player-wide effects must run once even on a multi-target card.
	if default_target_side == "enemy" and op in ["hp_damage", "hp_heal", "block_add", "status_add", "status_remove", "buff_add"]:
		match str(effect.get("target", "")):
			"front_enemy", "same_row", "back_enemy", "lowest_hp_enemy", "highest_attack_enemy":
				_apply_effect_to_enemy_group(effect, actor_side, default_target_side, card)
				return
			"random_enemy":
				_apply_effect_to_random_enemies(effect, actor_side, default_target_side, card)
				return
			"all_enemies":
				_apply_effect_to_all_enemies(effect, actor_side, default_target_side, card)
				return
	match op:
		"hp_damage":
			var target_side = resolve_target_side(effect, actor_side, default_target_side)
			var damage_amount = int(effect.get("amount", 0))
			if actor_side == "player" and not card.is_empty() and str(card.get("type", "")) == "attack":
				damage_amount += host.battle_traits.relic_bonus_total("attack_damage_add")
				damage_amount += host.battle_traits.power_attack_damage_add(card, effect)
				damage_amount += buff_amount(actor_side, "offense")
			deal_damage(actor_side, target_side, damage_amount, int(effect.get("times", 1)))
		"hp_heal":
			var heal_target = resolve_target_side(effect, actor_side, default_target_side)
			heal_side(heal_target, int(effect.get("amount", 0)))
		"block_add":
			var block_target = resolve_target_side(effect, actor_side, default_target_side)
			var block_amount = int(effect.get("amount", 0))
			if actor_side == "player" and not card.is_empty() and str(card.get("type", "")) == "skill":
				block_amount += host.battle_traits.relic_bonus_total("block_card_block_add")
				block_amount += host.battle_traits.power_skill_block_add()
			change_block(block_target, block_amount)
		"draw":
			if actor_side == "player":
				host._draw_cards(int(effect.get("amount", 0)))
		"energy_add":
			if actor_side == "player":
				host._battle()["energy"] = int(host._battle().get("energy", 0)) + int(effect.get("amount", 0))
		"status_add":
			var status_target = resolve_target_side(effect, actor_side, default_target_side)
			add_status(status_target, str(effect.get("status", "")), int(effect.get("stacks", 1)))
		"status_remove":
			var remove_target = resolve_target_side(effect, actor_side, default_target_side)
			remove_status(remove_target, str(effect.get("status", "")), int(effect.get("stacks", -1)))
		"card_add":
			host._add_battle_card(str(effect.get("card_id", "")), str(effect.get("to", "discard")), bool(effect.get("permanent", false)), int(effect.get("count", 1)))
		"hand_discard_random":
			host._discard_random_from_hand(int(effect.get("count", 1)))
		"buff_add":
			var buff_target = actor_side if actor_side == "player" and not effect.has("target") else resolve_target_side(effect, actor_side, default_target_side)
			var meta = host._ensure_dict(effect.get("meta", {}))
			add_buff(buff_target, str(effect.get("buff_id", "")), int(effect.get("turns", 1)), meta)
		"mp_add":
			host.state.mp += int(effect.get("amount", 0))
		"pressure_add":
			host.backflow_service.apply_backflow_pressure(int(effect.get("amount", 0)))
		"st_add":
			host.backflow_service.change_st(int(effect.get("amount", 0)))
		"st_sub":
			host.backflow_service.change_st(-int(effect.get("amount", 0)))
		"card_upgrade":
			host._upgrade_random_cards(int(effect.get("count", 1)))

func _apply_effect_to_all_enemies(effect: Dictionary, actor_side: String, default_target_side: String, card: Dictionary = {}) -> void:
	var single = effect.duplicate(true)
	single["target"] = "target"
	if actor_side == "player":
		host.state.log_event("敵全体　%s" % host._enemy_names_for_indices(host._living_enemy_indices()))
	for index_variant in host._living_enemy_indices():
		if host.state.phase != "battle":
			return
		if host._set_current_enemy_index(int(index_variant)):
			apply_battle_effect(single, actor_side, default_target_side, card)
	host._sync_enemy_mirror_from_current()

func _apply_effect_to_random_enemies(effect: Dictionary, actor_side: String, default_target_side: String, card: Dictionary = {}) -> void:
	var single = effect.duplicate(true)
	var times = maxi(1, int(single.get("times", 1)))
	single["target"] = "target"
	single["times"] = 1
	if actor_side == "player":
		host.state.log_event("ランダムな敵に%d回。" % times)
	for _i in range(times):
		var living = host._living_enemy_indices()
		if living.is_empty() or host.state.phase != "battle":
			return
		var index = int(living[host.rng.randi_range(0, living.size() - 1)])
		if host._set_current_enemy_index(index):
			apply_battle_effect(single, actor_side, default_target_side, card)
	host._sync_enemy_mirror_from_current()

func deal_damage(attacker_side: String, target_side: String, amount: int, times: int) -> void:
	for _i in range(times):
		var damaged_enemy_index = host._current_enemy_index() if target_side == "enemy" else -1
		var dmg = amount
		var consume_pursuit = false
		if status_value(attacker_side, "weak") > 0:
			dmg = int(floor(dmg * 0.75))
		if attacker_side == "enemy":
			dmg += host._enemy_attack_bonus()
			dmg = int(round(float(dmg) * host.encounter_builder.enemy_group_attack_multiplier()))
			dmg = int(round(float(dmg) * host._enemy_damage_multiplier()))
			consume_pursuit = status_value("enemy", "pursuit") > 0
		if status_value(target_side, "vulnerable") > 0:
			dmg = int(round(dmg * 1.5))
		if target_side == "enemy":
			dmg = host.battle_specials.apply_enemy_damage_reduction(dmg)
		elif target_side == "player":
			dmg = host.battle_specials.apply_player_damage_modifiers(dmg)
		dmg = maxi(0, dmg)
		var player_block_before = int(host._battle().get("player_block", 0)) if target_side == "player" else 0
		var dealt = apply_damage_to_side(target_side, dmg)
		if attacker_side == "enemy" and target_side == "player" and dmg > 0:
			_queue_enemy_attack_effect(dmg, mini(player_block_before, dmg), dealt)
		if dealt > 0 and target_side == "enemy":
			var enemies = host._ensure_array(host._battle().get("enemies", []))
			var damaged_enemy = host._ensure_dict(enemies[damaged_enemy_index]) if damaged_enemy_index >= 0 and damaged_enemy_index < enemies.size() else {}
			host.state.log_event("%s に%dダメージ。" % [host._enemy_display_name(damaged_enemy), dealt])
		if consume_pursuit:
			remove_status("enemy", "pursuit")
		if attacker_side == "player":
			host._battle()["turn_player_damage"] = int(host._battle().get("turn_player_damage", 0)) + dealt
		if target_side == "enemy" and int(host._battle().get("enemy_hp", 0)) <= 0:
			handle_enemy_defeated(damaged_enemy_index)
			if host.state.phase != "battle":
				return
		if target_side == "player" and host.state.hp <= 0:
			host._handle_defeat(host._enemy_group_name())
			return

func _queue_enemy_attack_effect(total_damage: int, blocked_damage: int, hp_damage: int) -> void:
	var attacker = host._current_enemy_state()
	var event = {
		"source_enemy_index": host._current_enemy_index(),
		"source_slot_index": int(attacker.get("slot_index", host._current_enemy_index())),
		"total_damage": total_damage,
		"blocked_damage": blocked_damage,
		"hp_damage": hp_damage,
		"block_broken": blocked_damage > 0 and int(host._battle().get("player_block", 0)) <= 0,
	}
	host._battle()["enemy_attack_effect_serial"] = int(host._battle().get("enemy_attack_effect_serial", 0)) + 1
	var pending = host._ensure_array(host._battle().get("pending_enemy_attack_effects", []))
	pending.append(event)
	while pending.size() > 16:
		pending.pop_front()
	host._battle()["pending_enemy_attack_effects"] = pending

func heal_side(side: String, amount: int) -> void:
	if side == "enemy":
		host._battle()["enemy_hp"] = mini(int(host._battle().get("enemy_max_hp", 0)), int(host._battle().get("enemy_hp", 0)) + amount)
		host._write_enemy_mirror_to_current()
	else:
		host.state.hp = mini(host.state.max_hp, host.state.hp + amount)

func change_block(side: String, amount: int) -> void:
	if amount > 0:
		amount += buff_amount(side, "defense")
	if side == "enemy":
		host._battle()["enemy_block"] = maxi(0, int(host._battle().get("enemy_block", 0)) + amount)
		host._write_enemy_mirror_to_current()
	else:
		host._battle()["player_block"] = maxi(0, int(host._battle().get("player_block", 0)) + amount)
		if host.state.phase == "battle" and amount > 0:
			host.battle_specials.try_unlock_locked_cards_from_block()

func apply_damage_to_side(side: String, amount: int) -> int:
	if amount <= 0:
		return 0
	if side == "enemy":
		var damaged_enemy_index = host._current_enemy_index()
		var block = int(host._battle().get("enemy_block", 0))
		var blocked = mini(block, amount)
		if blocked > 0:
			host._battle()["block_absorb_serial"] = int(host._battle().get("block_absorb_serial", 0)) + 1
			host._battle()["last_block_absorb_side"] = "enemy"
			host._battle()["last_block_absorb_enemy_index"] = damaged_enemy_index
		host._battle()["enemy_block"] = block - blocked
		var hp_damage = amount - blocked
		host._battle()["enemy_hp"] = maxi(0, int(host._battle().get("enemy_hp", 0)) - hp_damage)
		if hp_damage > 0:
			host._battle()["hp_damage_serial"] = int(host._battle().get("hp_damage_serial", 0)) + 1
			host._battle()["last_hp_damage_side"] = "enemy"
			host._battle()["last_hp_damage_enemy_index"] = damaged_enemy_index
		host._write_enemy_mirror_to_current()
		return hp_damage
	var player_block = int(host._battle().get("player_block", 0))
	var player_blocked = mini(player_block, amount)
	if player_blocked > 0:
		host._battle()["block_absorb_serial"] = int(host._battle().get("block_absorb_serial", 0)) + 1
		host._battle()["last_block_absorb_side"] = "player"
		host._battle()["last_block_absorb_enemy_index"] = -1
	host._battle()["player_block"] = player_block - player_blocked
	var dealt = amount - player_blocked
	host.state.hp = maxi(0, host.state.hp - dealt)
	if dealt > 0:
		host._battle()["hp_damage_serial"] = int(host._battle().get("hp_damage_serial", 0)) + 1
		host._battle()["last_hp_damage_side"] = "player"
		host._battle()["last_hp_damage_enemy_index"] = -1
		host.battle_traits.handle_power_player_damaged()
	return dealt

func handle_enemy_defeated(defeated_index: int = -1) -> void:
	var index = defeated_index if defeated_index >= 0 else int(host._battle().get("selected_enemy_index", -1))
	var enemies = host._ensure_array(host._battle().get("enemies", []))
	if index < 0 or index >= enemies.size():
		return
	var defeated = host._ensure_dict(enemies[index])
	var defeated_data = host._ensure_dict(defeated.get("data", {}))
	var defeated_tier = str(defeated_data.get("tier", host._battle().get("kind", "common")))
	var effect_kind = "boss" if ["boss", "final"].has(defeated_tier) or ["boss", "final"].has(str(host._battle().get("kind", ""))) else "elite" if defeated_tier == "elite" else "common"
	host.state.enemy_defeat_effect_serial += 1
	var defeat_effect = {
		"enemy": defeated_data.duplicate(true),
		"enemy_index": index,
		"slot_index": int(defeated.get("slot_index", index)),
		"effect_kind": effect_kind
	}
	host.state.last_enemy_defeat_effect = defeat_effect.duplicate(true)
	host.state.pending_enemy_defeat_effects.append(defeat_effect)
	while host.state.pending_enemy_defeat_effects.size() > 6:
		host.state.pending_enemy_defeat_effects.pop_front()
	defeated["hp"] = 0
	defeated["block"] = 0
	defeated["alive"] = false
	enemies[index] = defeated
	host._battle()["enemies"] = enemies
	host.state.log_event("%s を倒した。" % host._enemy_display_name(defeated))
	var relic_mp = host.battle_traits.relic_bonus_total("enemy_defeat_mp_add")
	if relic_mp != 0:
		host.state.mp += relic_mp
		host.state.log_event("レリック効果で MP %s%d。" % ["+" if relic_mp >= 0 else "", relic_mp])
	host.battle_traits.handle_power_enemy_defeated()
	var living = host._living_enemy_indices()
	if living.is_empty():
		host._on_battle_victory()
		return
	_advance_back_row_if_front_cleared()
	living = host._living_enemy_indices()
	host._battle()["selected_enemy_index"] = int(living[0])
	host._sync_enemy_mirror_from_current()

func _advance_back_row_if_front_cleared() -> void:
	if not host._living_enemy_indices_in_row("front").is_empty():
		return
	var back_indices = host._living_enemy_indices_in_row("back")
	if back_indices.is_empty():
		return
	var destination_slots = [1] if back_indices.size() == 1 else [0, 2]
	var enemies = host._ensure_array(host._battle().get("enemies", []))
	var names = []
	for i in range(back_indices.size()):
		var enemy_index = int(back_indices[i])
		var enemy_state = host._ensure_dict(enemies[enemy_index])
		host.encounter_builder.set_enemy_formation_position(enemy_state, int(destination_slots[i]), "front")
		enemies[enemy_index] = enemy_state
		names.append(str(host._ensure_dict(enemy_state.get("data", {})).get("name", "敵")))
	host._battle()["enemies"] = enemies
	host.state.log_event("前列が空いた。%s が前へ出た。" % "、".join(names))

func add_status(side: String, status_id: String, amount: int) -> void:
	if status_id == "":
		return
	if side == "enemy" and status_id == "vulnerable":
		amount += host.battle_traits.power_vulnerable_duration_add()
	var statuses = status_map(side)
	var previous = int(statuses.get(status_id, 0))
	statuses[status_id] = previous + amount
	set_status_map(side, statuses)
	if side == "enemy" and status_id in ["weak", "vulnerable"] and amount != 0:
		var recipient = host._enemy_display_name(host._current_enemy_state())
		host.state.log_event("%sの%s %d→%d。" % [recipient, host.run_text.status_label_for_ui(status_id), previous, statuses[status_id]])

func remove_status(side: String, status_id: String, amount: int = -1) -> void:
	if status_id == "debuff":
		_remove_debuffs(side, amount)
		return
	var statuses = status_map(side)
	if not statuses.has(status_id):
		return
	if amount < 0:
		statuses.erase(status_id)
	else:
		statuses[status_id] = int(statuses.get(status_id, 0)) - amount
		if int(statuses[status_id]) <= 0:
			statuses.erase(status_id)
	set_status_map(side, statuses)

func _remove_debuffs(side: String, amount: int = -1) -> void:
	var statuses = status_map(side)
	for status_id in ["weak", "vulnerable", "sedate"]:
		if not statuses.has(status_id):
			continue
		if amount < 0:
			statuses.erase(status_id)
		else:
			statuses[status_id] = int(statuses.get(status_id, 0)) - amount
			if int(statuses[status_id]) <= 0:
				statuses.erase(status_id)
	set_status_map(side, statuses)

func status_value(side: String, status_id: String) -> int:
	return int(status_map(side).get(status_id, 0))

func tick_statuses(side: String) -> void:
	var statuses = status_map(side)
	for status_id in ["weak", "vulnerable"]:
		if statuses.has(status_id):
			statuses[status_id] = int(statuses[status_id]) - 1
			if int(statuses[status_id]) <= 0:
				statuses.erase(status_id)
	set_status_map(side, statuses)

func tick_decaying_buffs(side: String) -> void:
	var buffs = buff_map(side)
	for buff_id in ["offense", "defense"]:
		if not buffs.has(buff_id):
			continue
		var entry = host._ensure_dict(buffs[buff_id])
		entry["amount"] = int(entry.get("amount", 0)) - 1
		if int(entry["amount"]) <= 0:
			buffs.erase(buff_id)
		else:
			buffs[buff_id] = entry
	set_buff_map(side, buffs)

func add_buff(side: String, buff_id: String, turns: int, meta: Dictionary = {}) -> void:
	if buff_id == "":
		return
	var buffs = buff_map(side)
	var current = host._ensure_dict(buffs.get(buff_id, {}))
	current["turns"] = maxi(int(current.get("turns", 0)), turns)
	current["amount"] = int(current.get("amount", 0)) + int(meta.get("amount", 0))
	if meta.has("mul"):
		current["mul"] = float(current.get("mul", 1.0)) * float(meta.get("mul", 1.0))
	buffs[buff_id] = current
	set_buff_map(side, buffs)

func buff_amount(side: String, buff_id: String) -> int:
	return int(host._ensure_dict(buff_map(side).get(buff_id, {})).get("amount", 0))

func consume_player_buff_amount(buff_id: String) -> int:
	var buffs = buff_map("player")
	if not buffs.has(buff_id):
		return 0
	var entry = host._ensure_dict(buffs[buff_id])
	var amount = int(entry.get("amount", 0))
	var turns = int(entry.get("turns", 1)) - 1
	if turns <= 0:
		buffs.erase(buff_id)
	else:
		entry["turns"] = turns
		buffs[buff_id] = entry
	set_buff_map("player", buffs)
	return amount

func _apply_effect_to_enemy_group(effect: Dictionary, actor_side: String, default_target_side: String, card: Dictionary = {}) -> void:
	var indices = host._enemy_indices_for_target_rule(str(effect.get("target", "")), card)
	if indices.is_empty():
		return
	if actor_side == "player":
		host.state.log_event("%s　%s" % [CardText.target_label(effect.target), host._enemy_names_for_indices(indices)])
	var single = effect.duplicate(true)
	single["target"] = "target"
	for index_variant in indices:
		if host.state.phase != "battle":
			return
		if host._set_current_enemy_index(int(index_variant)):
			apply_battle_effect(single, actor_side, default_target_side, card)
	host._sync_enemy_mirror_from_current()

func status_map(side: String) -> Dictionary:
	if side == "enemy":
		host._sync_enemy_mirror_from_current()
	return host._ensure_dict(host._battle().get("%s_statuses" % side, {}))

func set_status_map(side: String, value: Dictionary) -> void:
	host._battle()["%s_statuses" % side] = value
	if side == "enemy":
		host._write_enemy_mirror_to_current()

func buff_map(side: String) -> Dictionary:
	if side == "enemy":
		host._sync_enemy_mirror_from_current()
	return host._ensure_dict(host._battle().get("%s_buffs" % side, {}))

func set_buff_map(side: String, value: Dictionary) -> void:
	host._battle()["%s_buffs" % side] = value
	if side == "enemy":
		host._write_enemy_mirror_to_current()

func resolve_target_side(effect: Dictionary, actor_side: String, default_target_side: String) -> String:
	var target = str(effect.get("target", ""))
	match target:
		"actor":
			return actor_side
		"target":
			return default_target_side
		"all_enemies":
			return default_target_side
		"none":
			return ""
		_:
			return default_target_side if actor_side == "enemy" else actor_side
