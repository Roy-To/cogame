extends RefCounted

var _host_ref: WeakRef
var host:
	get:
		return _host_ref.get_ref()

func _init(run_director) -> void:
	_host_ref = weakref(run_director)

func start_battle(kind: String, enemy: Dictionary) -> void:
	if enemy.is_empty():
		host.state.log_event("敵データが見つからない。")
		host._handle_defeat("空白")
		return
	var max_hp = maxi(1, int(round(float(int(enemy.get("max_hp", 40))) * host._tutorial_enemy_hp_multiplier(kind))))
	var enemies = [make_enemy_state(enemy.duplicate(true), max_hp, 1, "front", "center")]
	start_battle_with_enemies(kind, enemies)

func start_encounter_for_kind(kind: String, template_id: String = "") -> void:
	var enemies = build_battle_enemies_from_template(kind, template_id)
	if enemies.is_empty():
		start_battle(kind, _pick_enemy_for_kind(kind))
		return
	var resolved_template_id = str(host._ensure_dict(enemies[0]).get("encounter_template_id", ""))
	start_battle_with_enemies(kind, enemies, resolved_template_id)

func start_battle_with_enemies(kind: String, enemies: Array, template_id: String = "") -> void:
	host.state.run_battle_count += 1
	host.state.run_battle_kinds[kind] = int(host.state.run_battle_kinds.get(kind, 0)) + 1
	var primary = host._ensure_dict(enemies[0])
	var leader = primary
	for enemy_state_variant in enemies:
		var enemy_state = host._ensure_dict(enemy_state_variant)
		if bool(enemy_state.get("is_encounter_leader", false)):
			leader = enemy_state
			break
	host.state.battle = {
		"kind": kind,
		"encounter_template_id": template_id if template_id != "" else str(primary.get("encounter_template_id", "")),
		"enemies": enemies,
		"enemy_attack_multiplier": _enemy_attack_multiplier_for_group(enemies, kind),
		"selected_enemy_index": 0,
		"enemy": host._ensure_dict(primary.get("data", {})).duplicate(true),
		"encounter_leader": host._ensure_dict(leader.get("data", {})).duplicate(true),
		"enemy_max_hp": int(primary.get("max_hp", 0)),
		"enemy_hp": int(primary.get("hp", 0)),
		"enemy_block": int(primary.get("block", 0)),
		"enemy_statuses": host._ensure_dict(primary.get("statuses", {})).duplicate(true),
		"enemy_buffs": host._ensure_dict(primary.get("buffs", {})).duplicate(true),
		"enemy_pattern_index": int(primary.get("pattern_index", 0)),
		"enemy_phase_index": int(primary.get("phase_index", 0)),
		"player_block": 0,
		"block_absorb_serial": 0,
		"last_block_absorb_side": "",
		"last_block_absorb_enemy_index": -1,
		"hp_damage_serial": 0,
		"last_hp_damage_side": "",
		"last_hp_damage_enemy_index": -1,
		"enemy_attack_effect_serial": 0,
		"pending_enemy_attack_effects": [],
		"player_statuses": {},
		"player_buffs": {},
		"draw_pile": host._shuffled_battle_deck(),
		"discard_pile": [],
		"hand": [],
		"exhaust_pile": [],
		"energy": 0,
		"turn": 1,
		"played_this_turn": 0,
		"attacks_played_this_turn": 0,
		"skills_played_this_turn": 0,
		"active_powers": [],
		"power_turn_flags": {},
		"carried_energy": 0,
		"turn_player_damage": 0,
		"player_damage_history": [],
		"special_cycle_turns": 0,
		"after_combat_effects": [],
		"corridor_loop_active": false,
		"corridor_section_index": 0,
		"lock_unlock_tiers_used": 0,
		"damage_in_window": 0,
		"window_turns": 0,
		"next_intent": "",
		"phase_name": "",
		"first_hit_reduction_used": false
	}
	host.state.phase = "battle"
	host._apply_battle_start_effects()
	host.backflow_service.apply_pending_enemy_warp_to_battle(host.backflow_service.consume_pending_enemy_warp())
	host._sync_enemy_phase(true)
	host.battle_specials.prime_battle_special_state()
	host._begin_player_turn(true)
	if template_id == "tutorial_day1_basic":
		host.state.battle["tutorial_step"] = 1
	elif template_id == "tutorial_day1_formation":
		host.state.battle["tutorial_step"] = 2
		_set_tutorial_opening_hand(["atk_line_cut", "def_defend", "atk_strike", "skl_breath", "atk_heavy_strike"])
	host.backflow_service.resolve_pending_backflows()
	# Opening effects can visit every enemy. Keep their original resolution
	# order, then give the player a target an ordinary attack can reach.
	host.battle_engine.restore_player_target(host)
	host.state.log_event("%s 戦開始。" % host._enemy_group_name())
	host._update_enemy_intent()

func build_battle_enemies(kind: String, primary_enemy: Dictionary) -> Array:
	var template_enemies = build_battle_enemies_from_template(kind)
	if not template_enemies.is_empty():
		return template_enemies
	var result = []
	var enemy_pool = [primary_enemy.duplicate(true)]
	if kind == "common":
		var count = 1
		var roll = host.rng.randf()
		if roll >= 0.88:
			count = 3
		elif roll >= 0.55:
			count = 2
		while enemy_pool.size() < count and not host.data.common_enemies.is_empty():
			enemy_pool.append(host._ensure_dict(host.data.common_enemies[host.rng.randi_range(0, host.data.common_enemies.size() - 1)]).duplicate(true))
	elif kind == "elite" and host.rng.randf() >= 0.65 and not host.data.common_enemies.is_empty():
		enemy_pool.append(host._ensure_dict(host.data.common_enemies[host.rng.randi_range(0, host.data.common_enemies.size() - 1)]).duplicate(true))
	var visible_count = mini(3, enemy_pool.size())
	var hp_mul = host._tutorial_enemy_hp_multiplier(kind) * _enemy_count_hp_multiplier(visible_count, kind)
	for i in range(visible_count):
		var enemy = host._ensure_dict(enemy_pool[i]).duplicate(true)
		var max_hp = maxi(1, int(round(float(int(enemy.get("max_hp", 40))) * hp_mul)))
		var row = enemy_row_for_slot(i, visible_count)
		var slot_index = _enemy_slot_index_for_legacy_position(i, visible_count)
		var column = _enemy_column_for_slot(slot_index)
		result.append(make_enemy_state(enemy, max_hp, slot_index, row, column))
	return result

func build_battle_enemies_from_template(kind: String, template_id: String = "", combatant_overrides: Dictionary = {}) -> Array:
	if template_id in ["tutorial_day1_basic", "tutorial_day1_formation"]:
		return _build_tutorial_day1_enemies(template_id)
	var template = host.data.get_encounter_template(template_id) if template_id != "" else {}
	if template.is_empty():
		var templates = host._ensure_array(host.data.encounter_templates_by_kind.get(kind, []))
		if templates.is_empty():
			return []
		var available_templates = []
		for template_variant in templates:
			var candidate = host._ensure_dict(template_variant)
			if encounter_template_is_available(candidate):
				available_templates.append(candidate)
		if available_templates.is_empty():
			available_templates = templates
		template = _weighted_template_choice(available_templates)
	var slots = host._ensure_array(template.get("slots", []))
	if slots.is_empty():
		return []
	var hp_mul = host._tutorial_enemy_hp_multiplier(kind) * float(template.get("hp_multiplier", 1.0)) * _encounter_progress_hp_multiplier(kind)
	var result = []
	for slot_variant in slots:
		if result.size() >= 5:
			break
		var slot = host._ensure_dict(slot_variant)
		var combatant_id = str(slot.get("enemy_id", ""))
		var enemy = host._ensure_dict(combatant_overrides.get(combatant_id, {})).duplicate(true)
		if enemy.is_empty():
			enemy = host.data.get_combatant(combatant_id)
		if enemy.is_empty():
			continue
		var requested_row = str(slot.get("row", "front"))
		var row = "back" if requested_row == "back" else "front"
		var slot_index = result.size()
		var column = _enemy_column_for_slot(slot_index)
		var slot_hp_mul = maxf(0.01, float(slot.get("hp_multiplier", 1.0)))
		var max_hp = maxi(1, int(round(float(int(enemy.get("max_hp", 40))) * hp_mul * slot_hp_mul)))
		var enemy_state = make_enemy_state(enemy, max_hp, slot_index, row, column)
		enemy_state["is_encounter_leader"] = bool(slot.get("leader", false))
		enemy_state["encounter_template_id"] = str(template.get("id", ""))
		enemy_state["encounter_attack_multiplier"] = float(template.get("attack_multiplier", 1.0)) * _encounter_progress_attack_multiplier(kind)
		result.append(enemy_state)
	if result.is_empty():
		return []
	layout_enemy_states(result)
	result.sort_custom(func(a, b): return int(host._ensure_dict(a).get("slot_index", 0)) < int(host._ensure_dict(b).get("slot_index", 0)))
	return result

func _build_tutorial_day1_enemies(template_id: String) -> Array:
	var specs = [
		{"enemy_id": "enm_small_shadow", "row": "front", "leader": true}
	]
	var hp_multiplier = 0.52
	var attack_multiplier = 0.62
	if template_id == "tutorial_day1_formation":
		specs = [
			{"enemy_id": "enm_paper_doll", "row": "front", "leader": true},
			{"enemy_id": "enm_small_shadow", "row": "front", "leader": false},
			{"enemy_id": "enm_whisper", "row": "back", "leader": false}
		]
		hp_multiplier = 0.36
		attack_multiplier = 0.50
	var result = []
	for spec_variant in specs:
		var spec = host._ensure_dict(spec_variant)
		var enemy = host.data.get_combatant(str(spec.get("enemy_id", "")))
		if enemy.is_empty():
			continue
		var max_hp = maxi(1, int(round(float(int(enemy.get("max_hp", 40))) * hp_multiplier)))
		var enemy_state = make_enemy_state(enemy, max_hp, result.size(), str(spec.get("row", "front")), "center")
		enemy_state["is_encounter_leader"] = bool(spec.get("leader", false))
		enemy_state["encounter_template_id"] = template_id
		enemy_state["encounter_attack_multiplier"] = attack_multiplier
		result.append(enemy_state)
	layout_enemy_states(result)
	result.sort_custom(func(a, b): return int(host._ensure_dict(a).get("slot_index", 0)) < int(host._ensure_dict(b).get("slot_index", 0)))
	return result

func _set_tutorial_opening_hand(card_ids: Array) -> void:
	var battle = host._battle()
	var pool = host._ensure_array(battle.get("hand", [])).duplicate(true)
	pool.append_array(host._ensure_array(battle.get("draw_pile", [])).duplicate(true))
	var fixed_hand = []
	for card_id_variant in card_ids:
		var card_id = str(card_id_variant)
		for index in range(pool.size()):
			var card = host._ensure_dict(pool[index])
			if str(card.get("base_id", card.get("id", ""))) != card_id:
				continue
			fixed_hand.append(card)
			pool.remove_at(index)
			break
	battle["hand"] = fixed_hand
	battle["draw_pile"] = pool

func layout_enemy_states(enemies: Array) -> void:
	var front_states = []
	var back_states = []
	for enemy_state_variant in enemies:
		var enemy_state = host._ensure_dict(enemy_state_variant)
		if str(enemy_state.get("row", "front")) == "back":
			back_states.append(enemy_state)
		else:
			front_states.append(enemy_state)
	while front_states.size() > 3 and back_states.size() < 2:
		back_states.push_front(front_states.pop_back())
	while back_states.size() > 2 and front_states.size() < 3:
		front_states.append(back_states.pop_front())
	var front_slots = [1] if front_states.size() == 1 else ([0, 2] if front_states.size() == 2 else [0, 1, 2])
	for i in range(mini(3, front_states.size())):
		set_enemy_formation_position(front_states[i], int(front_slots[i]), "front")
	for i in range(mini(2, back_states.size())):
		set_enemy_formation_position(back_states[i], 3 + i, "back")

func set_enemy_formation_position(enemy_state: Dictionary, slot_index: int, row: String) -> void:
	enemy_state["slot_index"] = _sanitize_enemy_slot_index(slot_index)
	enemy_state["row"] = _sanitize_enemy_row(row)
	enemy_state["column"] = _enemy_column_for_slot(slot_index)
	enemy_state["row_label"] = enemy_row_label(row)

func _weighted_template_choice(templates: Array) -> Dictionary:
	var total = 0.0
	for template_variant in templates:
		total += maxf(0.0, float(host._ensure_dict(template_variant).get("weight", 1.0)))
	if total <= 0.0:
		return host._ensure_dict(templates[0]).duplicate(true)
	var roll = host.rng.randf_range(0.0, total)
	for template_variant in templates:
		var template = host._ensure_dict(template_variant)
		roll -= maxf(0.0, float(template.get("weight", 1.0)))
		if roll <= 0.0:
			return template.duplicate(true)
	return host._ensure_dict(templates[0]).duplicate(true)

func encounter_template_is_available(template: Dictionary) -> bool:
	var gate = host._ensure_dict(host.data.encounter_template_gates.get(str(template.get("id", "")), {}))
	var allowed_days = host._ensure_array(gate.get("days", []))
	if not allowed_days.is_empty():
		var day_allowed = false
		for day_variant in allowed_days:
			if int(day_variant) == host.state.day:
				day_allowed = true
				break
		if not day_allowed:
			return false
	if host.state.day < int(gate.get("min_day", 1)):
		return false
	var power_count = 0
	for card_variant in host.state.deck:
		if str(host._ensure_dict(card_variant).get("type", "")) == "power":
			power_count += 1
	return power_count >= int(gate.get("min_power_cards", 0))

func make_enemy_state(enemy: Dictionary, max_hp: int, slot_index: int, row: String, column: String) -> Dictionary:
	var scaled_max_hp = maxi(1, int(ceil(float(max_hp) * host._enemy_hp_multiplier())))
	return {
		"data": enemy.duplicate(true),
		"slot_index": _sanitize_enemy_slot_index(slot_index),
		"row": _sanitize_enemy_row(row),
		"column": _sanitize_enemy_column(column),
		"row_label": enemy_row_label(_sanitize_enemy_row(row)),
		"max_hp": scaled_max_hp,
		"hp": scaled_max_hp,
		"block": 0,
		"statuses": {},
		"buffs": {},
		"pattern_index": 0,
		"phase_index": 0,
		"next_intent": "",
		"next_intent_type": "special",
		"phase_name": "",
		"alive": true,
		"guarding": bool(enemy.get("guarding", false)),
		"taunt": bool(enemy.get("taunt", false))
	}

func _enemy_count_hp_multiplier(count: int, kind: String) -> float:
	if kind == "boss" or kind == "final":
		return 1.0
	match count:
		2:
			return 0.58
		3:
			return 0.42
		4:
			return 0.34
		5:
			return 0.29
		_:
			return 1.0

func _encounter_progress_hp_multiplier(kind: String) -> float:
	# The first boss comes before the player earns any boss relics.
	if kind == "boss" and host.state.day == 2 and host.state.run_mode == host.RUN_MODE_NORMAL and not host.is_tutorial_run():
		return 0.95
	if not ["common", "elite"].has(kind):
		return 1.0
	if host.state.day >= 6:
		return 1.15 if kind == "common" else 1.18
	if host.state.day >= 5:
		return 1.08 if kind == "common" else 1.10
	if host.state.day >= 3:
		return 1.03 if kind == "common" else 1.04
	return 1.0

func _encounter_progress_attack_multiplier(kind: String) -> float:
	if not ["common", "elite"].has(kind):
		return 1.0
	if host.state.day >= 6:
		return 1.0 if kind == "common" else 1.02
	if host.state.day >= 5:
		return 0.90 if kind == "common" else 0.92
	if host.state.day >= 3:
		return 1.05
	return 1.0

func _enemy_attack_multiplier_for_group(enemies: Array, kind: String) -> float:
	if kind == "boss":
		return _boss_progress_attack_multiplier() * _template_attack_multiplier_for_group(enemies)
	if kind == "final":
		var final_multiplier = 0.75
		if not enemies.is_empty():
			var final_id = str(host._ensure_dict(host._ensure_dict(_encounter_leader_state(enemies)).get("data", {})).get("id", ""))
			if final_id == "boss7_fiction_world":
				final_multiplier = 1.15
			elif final_id == "boss7_normal_self":
				final_multiplier = 0.9
		return final_multiplier * _template_attack_multiplier_for_group(enemies)
	for enemy_state_variant in enemies:
		var enemy_state = host._ensure_dict(enemy_state_variant)
		if enemy_state.has("encounter_attack_multiplier"):
			return float(enemy_state.get("encounter_attack_multiplier", 1.0))
	return _enemy_count_attack_multiplier(enemies.size(), kind)

func _template_attack_multiplier_for_group(enemies: Array) -> float:
	for enemy_state_variant in enemies:
		var enemy_state = host._ensure_dict(enemy_state_variant)
		if enemy_state.has("encounter_attack_multiplier"):
			return float(enemy_state.get("encounter_attack_multiplier", 1.0))
	return 1.0

func _encounter_leader_state(enemies: Array) -> Dictionary:
	for enemy_state_variant in enemies:
		var enemy_state = host._ensure_dict(enemy_state_variant)
		if bool(enemy_state.get("is_encounter_leader", false)):
			return enemy_state
	return host._ensure_dict(enemies[0]) if not enemies.is_empty() else {}

func _enemy_count_attack_multiplier(count: int, kind: String) -> float:
	if kind == "boss" or kind == "final":
		return 1.0
	match count:
		2:
			return 0.75
		3:
			return 0.55
		4:
			return 0.42
		5:
			return 0.36
		_:
			return 1.0

func _boss_progress_attack_multiplier() -> float:
	if host.state.day >= 6:
		return 0.95
	if host.state.day >= 4:
		return 0.82
	if host.state.day >= 2:
		return 0.65
	return 1.0

func enemy_row_for_slot(index: int, count: int) -> String:
	if count <= 3:
		return "front"
	return "front" if index < 3 else "back"

func _enemy_slot_index_for_legacy_position(index: int, count: int) -> int:
	match count:
		1:
			return 1
		2:
			return 0 if index == 0 else 2
		_:
			return clampi(index, 0, 4)

func enemy_row_for_slot_index(slot_index: int) -> String:
	match _sanitize_enemy_slot_index(slot_index):
		0, 1, 2:
			return "front"
		_:
			return "back"

func _enemy_column_for_slot(slot_index: int) -> String:
	match _sanitize_enemy_slot_index(slot_index):
		0, 3:
			return "left"
		1:
			return "center"
		_:
			return "right"

func _sanitize_enemy_slot_index(slot_index: int) -> int:
	return clampi(slot_index, 0, 4)

func _sanitize_enemy_row(row: String) -> String:
	return row if ["front", "back"].has(row) else "front"

func _sanitize_enemy_column(column: String) -> String:
	return column if ["left", "center", "right"].has(column) else "center"

func enemy_row_label(row: String) -> String:
	match row:
		"front":
			return "前列"
		"back":
			return "後列"
		_:
			return "前列"

func enemy_group_attack_multiplier() -> float:
	if host._battle().has("enemy_attack_multiplier"):
		return float(host._battle().get("enemy_attack_multiplier", 1.0))
	match host._living_enemy_indices().size():
		2:
			return 0.85
		3:
			return 0.70
		_:
			return 1.0

func _pick_enemy_for_kind(kind: String) -> Dictionary:
	match kind:
		"common":
			if host.data.common_enemies.is_empty():
				return {"name": "記憶の断片", "max_hp": 40, "pattern": []}
			return host._ensure_dict(host.data.common_enemies[host.rng.randi_range(0, host.data.common_enemies.size() - 1)]).duplicate(true)
		"elite":
			if host.data.elite_enemies.is_empty():
				return {"name": "濃い気配", "max_hp": 60, "pattern": []}
			return host._ensure_dict(host.data.elite_enemies[host.rng.randi_range(0, host.data.elite_enemies.size() - 1)]).duplicate(true)
		"boss":
			var pool = host.data.boss_pool_for_day(host.state.day)
			if not pool.is_empty():
				return host._ensure_dict(pool[host.rng.randi_range(0, pool.size() - 1)]).duplicate(true)
			return host.data.boss_for_day(host.state.day)
		_:
			return {"name": "影", "max_hp": 40, "pattern": []}

func configure_normal_final_boss(enemy: Dictionary) -> Dictionary:
	if enemy.is_empty():
		return enemy
	var has_mirror_self = false
	for special_variant in host._ensure_array(enemy.get("specials", [])):
		if str(host._ensure_dict(special_variant).get("id", "")) == "mirror_self":
			has_mirror_self = true
			break
	if not has_mirror_self:
		return enemy
	var attack_cards = 0
	var skill_cards = 0
	var memory_cards = 0
	for card_variant in host.state.deck:
		var card = host._ensure_dict(card_variant)
		match str(card.get("type", "")):
			"attack":
				attack_cards += 1
			"skill":
				skill_cards += 1
		if str(card.get("rarity", "")) == "memory":
			memory_cards += 1
	var tuned = enemy.duplicate(true)
	tuned["max_hp"] = 150 + (host.state.deck.size() * 2) + (memory_cards * 4)
	var actions = host._ensure_dict(tuned.get("actions", {})).duplicate(true)
	if actions.has("m_slash"):
		var slash = host._ensure_dict(actions["m_slash"]).duplicate(true)
		var effects = host._ensure_array(slash.get("effects", [])).duplicate(true)
		if not effects.is_empty():
			effects[0] = host._ensure_dict(effects[0]).duplicate(true)
			effects[0]["amount"] = 7 + attack_cards
			slash["effects"] = effects
		actions["m_slash"] = slash
	if actions.has("m_guard"):
		var guard = host._ensure_dict(actions["m_guard"]).duplicate(true)
		var effects_guard = host._ensure_array(guard.get("effects", [])).duplicate(true)
		if not effects_guard.is_empty():
			effects_guard[0] = host._ensure_dict(effects_guard[0]).duplicate(true)
			effects_guard[0]["amount"] = 10 + skill_cards
			guard["effects"] = effects_guard
		actions["m_guard"] = guard
	if actions.has("m_burst"):
		var burst = host._ensure_dict(actions["m_burst"]).duplicate(true)
		var effects_burst = host._ensure_array(burst.get("effects", [])).duplicate(true)
		if not effects_burst.is_empty():
			effects_burst[0] = host._ensure_dict(effects_burst[0]).duplicate(true)
			effects_burst[0]["amount"] = 6 + memory_cards
			burst["effects"] = effects_burst
		actions["m_burst"] = burst
	tuned["actions"] = actions
	return tuned

func configure_true_final_boss(enemy: Dictionary) -> Dictionary:
	var curse_count = 0
	for card_variant in host.state.deck:
		var card = host._ensure_dict(card_variant)
		if str(card.get("type", "")) == "curse" or str(card.get("rarity", "")) == "curse":
			curse_count += 1
	var excess_cards = maxi(0, host.state.deck.size() - 24)
	var tuned = enemy.duplicate(true)
	tuned["max_hp"] = maxi(100, int(enemy.get("max_hp", 180)) - (curse_count * 12) - (excess_cards * 3))
	return tuned
