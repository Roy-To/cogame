extends SceneTree

const DataStore = preload("res://scripts/core/data_store.gd")
const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")

var data = DataStore.new()
var statuses = {}
var failures = []
var warnings = []

var allowed_missing_relics = {}

var implemented_relic_passives = {
	"attack_damage_add": true,
	"battle_end_heal_add": true,
	"battle_end_mp_add": true,
	"battle_start_block_add": true,
	"battle_start_draw_add": true,
	"battle_start_enemy_statuses": true,
	"battle_win_mp_add": true,
	"block_card_block_add": true,
	"card_reward_choice_add": true,
	"common_win_mp_add": true,
	"day_action_mp_add": true,
	"day_mp_gain_flat": true,
	"day_mp_gain_mul": true,
	"enemy_defeat_mp_add": true,
	"first_hit_damage_reduction": true,
	"first_power_play_block_add": true,
	"first_power_play_draw_add": true,
	"night_start_heal_add": true,
	"question_bonus_positive_choices": true,
	"question_ambush_avoid": true,
	"power_play_block_add": true,
	"power_play_enemy_damage": true,
	"power_play_heal_add": true,
	"rest_heal_ratio_add": true,
	"shop_remove_cost_mul": true,
	"shop_remove_extra": true,
	"shop_remove_free": true,
	"skill_play_heal_add": true,
	"turn_start_block_roll_amount": true,
	"turn_start_block_roll_chance": true,
	"turn_start_draw_add": true,
	"turn_start_enemy_damage": true,
	"turn_start_random_enemy_damage": true,
	"turn_start_random_hand_cost_down": true
}

var implemented_effect_ops = {
	"base_energy_add": true, "block_add": true, "buff_add": true, "card_add": true,
	"card_upgrade": true, "distortion_add": true, "distortion_sub": true, "draw": true,
	"energy_add": true, "event_ambush": true, "flag_add": true, "hand_discard_random": true, "hp_damage": true,
	"hp_heal": true, "max_hp_add": true, "mp_add": true, "pressure_add": true,
	"queue_backflow_roll": true, "st_add": true, "st_sub": true, "status_add": true,
	"status_remove": true
}

var implemented_effect_targets = {
	"actor": true, "all_enemies": true, "back_enemy": true, "front_enemy": true,
	"highest_attack_enemy": true, "lowest_hp_enemy": true, "random_enemy": true,
	"same_row": true, "target": true, "none": true
}

var implemented_enemy_specials = {
	"card_locking": true, "corridor_loop": true, "fiction_cleanse": true,
	"final_blank_each_turn": true, "final_door_check": true, "mirror_self": true,
	"power_reaction": true, "pursuit_on_many_cards": true, "reflect_charge": true, "task_deadline": true
}

var implemented_buff_ids = {
	"damage_taken_mul": true, "hand_limit_add": true, "next_battles_enemy_warp": true,
	"next_night_block_start": true, "next_night_heal_start": true,
	"next_turn_draw_add": true, "next_turn_energy_add": true,
	"night_elite_reward_boost": true, "night_reward_extra_choice": true,
	"offense": true, "defense": true
}

var implemented_card_mods = {"enemy_damage_mul": true}

var pseudo_statuses = {
	"debuff": true,
	"fury": true
}

func _init() -> void:
	statuses = _ensure_dict(_load_json("res://data/statuses.json"))
	_check_duplicate_ids("cards+curses", data.all_cards)
	_check_duplicate_ids("relics", data.relics)
	_check_relic_passives()
	_check_boss_relic_energy_contract()
	_check_duplicate_ids("events", data.day_events + data.night_events)
	_check_duplicate_ids("enemies", data.enemies)
	_check_duplicate_ids("bosses", data.bosses)
	_check_duplicate_ids("encounter_templates", data.encounter_templates)
	_check_starting_deck()
	_check_day_schedule()
	_check_fixed_day_night_events()
	_check_books_and_statuses()
	_check_backflow_curses()
	_check_backflow_contract()
	_check_boss_route_refs()
	_check_boss_action_refs()
	_check_card_targets()
	_check_encounter_templates()
	_check_encounter_template_gates()
	_check_encounter_template_startup()
	_check_all_payload_refs()
	if not warnings.is_empty():
		for warning in warnings:
			print("Data reference warning: %s" % warning)
	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		quit(1)
		return
	print("Data reference checks: ok")
	quit()

func _check_duplicate_ids(label: String, items: Array) -> void:
	var seen = {}
	for item_variant in items:
		var item = _ensure_dict(item_variant)
		var item_id = str(item.get("id", ""))
		if item_id == "":
			failures.append("%s contains item with empty id" % label)
			continue
		if seen.has(item_id):
			failures.append("%s contains duplicate id: %s" % [label, item_id])
		seen[item_id] = true

func _check_relic_passives() -> void:
	for relic_variant in data.relics:
		var relic = _ensure_dict(relic_variant)
		for key_variant in _ensure_dict(relic.get("passive", {})).keys():
			var key = str(key_variant)
			if not implemented_relic_passives.has(key):
				failures.append("relic %s uses unimplemented passive: %s" % [str(relic.get("id", "")), key])

func _check_boss_relic_energy_contract() -> void:
	var pool_counts = {"boss_day2": 0, "boss_day4": 0, "boss_day6": 0}
	for relic_variant in data.relics:
		var relic = _ensure_dict(relic_variant)
		var pool = str(relic.get("pool", ""))
		if not pool_counts.has(pool):
			continue
		pool_counts[pool] = int(pool_counts.get(pool, 0)) + 1
		var energy_add = 0
		for effect_variant in _ensure_array(relic.get("on_gain_effects", [])):
			var effect = _ensure_dict(effect_variant)
			if str(effect.get("op", "")) == "base_energy_add":
				energy_add += int(effect.get("amount", 0))
		if energy_add != 1:
			failures.append("boss relic %s in %s must add exactly one base energy" % [str(relic.get("id", "")), pool])
	for pool in pool_counts.keys():
		if int(pool_counts[pool]) == 0:
			failures.append("boss relic pool is empty: %s" % pool)

func _check_starting_deck() -> void:
	for card_id_variant in _ensure_array(data.run_config.get("starting_deck", [])):
		_require_card(str(card_id_variant), "run_config.starting_deck")

func _check_day_schedule() -> void:
	var days = _ensure_dict(data.day_schedule.get("days", {}))
	var templates = _ensure_dict(data.day_schedule.get("night_templates", {}))
	var allowed_tokens = {"C": true, "?": true, "E?": true, "REST": true, "R": true, "BOSS": true, "FINAL": true}
	for day in range(1, 8):
		var day_key = str(day)
		var day_data = _ensure_dict(days.get(day_key, {}))
		if day_data.is_empty():
			failures.append("day_schedule is missing day %s" % day_key)
			continue
		for event_id_variant in _ensure_array(day_data.get("fixed_events", [])):
			_require_event(str(event_id_variant), "day_schedule.days.%s.fixed_events" % day_key)
		var template_id = str(day_data.get("night_template", ""))
		if template_id == "" or not templates.has(template_id):
			failures.append("day_schedule day %s references missing night_template: %s" % [day_key, template_id])
	for template_id_variant in templates.keys():
		var template_id = str(template_id_variant)
		var tokens = _ensure_array(templates.get(template_id, []))
		if tokens.is_empty():
			failures.append("night template is empty: %s" % template_id)
		for token_variant in tokens:
			var token = str(token_variant)
			if not allowed_tokens.has(token):
				failures.append("night template %s uses unknown token: %s" % [template_id, token])

func _check_fixed_day_night_events() -> void:
	var events = _ensure_array(data.fixed_day_night_events.get("events", []))
	_check_duplicate_ids("fixed_day_night_events", events)
	for event_variant in events:
		var event = _ensure_dict(event_variant)
		var event_id = str(event.get("id", ""))
		var day = int(event.get("day", 0))
		var slot = str(event.get("slot", ""))
		var trigger = str(event.get("trigger", ""))
		if day < 1 or day > 7:
			failures.append("fixed event %s has invalid day: %d" % [event_id, day])
		if slot != "day" and slot != "night":
			failures.append("fixed event %s has invalid slot: %s" % [event_id, slot])
		var expected_trigger = "day_intro" if slot == "day" else "night_intro"
		if trigger != expected_trigger:
			failures.append("fixed event %s has trigger=%s, expected %s" % [event_id, trigger, expected_trigger])
		var variants = _ensure_dict(event.get("variants", {}))
		for variant_id in ["first_loop", "loop_2_plus"]:
			var variant = _ensure_dict(variants.get(variant_id, {}))
			if variant.is_empty() or str(variant.get("title", "")).strip_edges() == "" or _ensure_array(variant.get("text_blocks", [])).is_empty():
				failures.append("fixed event %s has incomplete %s variant" % [event_id, variant_id])

func _check_books_and_statuses() -> void:
	for book_id_variant in data.books.keys():
		var book_id = str(book_id_variant)
		var book = _ensure_dict(data.books.get(book_id, {}))
		if str(book.get("id", "")) != book_id:
			failures.append("book dictionary key/id mismatch: %s/%s" % [book_id, str(book.get("id", ""))])
		if _ensure_array(book.get("reads", [])).is_empty():
			failures.append("book has no reads: %s" % book_id)
		_require_relic(str(book.get("completion_relic_id", "")), "books.%s.completion_relic_id" % book_id)
	for status_id_variant in statuses.keys():
		var status_id = str(status_id_variant)
		var status = _ensure_dict(statuses.get(status_id, {}))
		if str(status.get("id", "")) != status_id:
			failures.append("status dictionary key/id mismatch: %s/%s" % [status_id, str(status.get("id", ""))])

func _check_backflow_curses() -> void:
	for card_id_variant in _ensure_array(data.backflow_events.get("curses", [])):
		_require_card(str(card_id_variant), "backflow_events.curses")

func _check_backflow_contract() -> void:
	var allowed_rolls = {"mp_leak": true, "vulnerable": true, "weak": true, "sedate": true, "combat_curse": true}
	var allowed_warp_keys = {"block": true, "fury": true, "reflect": true, "hp_mul": true, "str": true}
	var allowed_top_level_keys = {
		"curse_counts_by_day": true, "curses": true, "day_weights": true,
		"enemy_warp_by_day": true, "forced_event_resolutions": true,
		"forced_events": true, "forced_events_by_day": true,
		"mp_leak_amount_by_day": true, "pressure_to_st_multiplier": true
	}
	for key_variant in data.backflow_events.keys():
		var key = str(key_variant)
		if not allowed_top_level_keys.has(key):
			failures.append("backflow_events uses unknown top-level key: %s" % key)
	var weights_by_day = _ensure_dict(data.backflow_events.get("day_weights", {}))
	var warps_by_day = _ensure_dict(data.backflow_events.get("enemy_warp_by_day", {}))
	var forced_by_day = _ensure_dict(data.backflow_events.get("forced_events_by_day", {}))
	var resolutions = _ensure_dict(data.backflow_events.get("forced_event_resolutions", {}))
	var curse_counts = _ensure_dict(data.backflow_events.get("curse_counts_by_day", {}))
	for day in range(1, 8):
		var day_key = str(day)
		var weights = _ensure_dict(weights_by_day.get(day_key, {}))
		if weights.is_empty():
			failures.append("backflow day is missing weights: %s" % day_key)
		for roll_variant in weights.keys():
			var roll = str(roll_variant)
			if not allowed_rolls.has(roll):
				failures.append("backflow day %s uses unknown roll: %s" % [day_key, roll])
			if float(weights.get(roll, 0)) < 0.0:
				failures.append("backflow day %s has negative weight: %s" % [day_key, roll])
		var warp = _ensure_dict(warps_by_day.get(day_key, {}))
		for warp_key_variant in warp.keys():
			var warp_key = str(warp_key_variant)
			if not allowed_warp_keys.has(warp_key):
				failures.append("backflow day %s uses unknown enemy warp key: %s" % [day_key, warp_key])
		var day_curse_counts = _ensure_array(curse_counts.get(day_key, []))
		if day_curse_counts.is_empty():
			failures.append("backflow day %s has no curse counts" % day_key)
		for curse_count_variant in day_curse_counts:
			if int(curse_count_variant) < 1:
				failures.append("backflow day %s has invalid curse count" % day_key)
		for event_id_variant in _ensure_array(forced_by_day.get(day_key, [])):
			var event_id = str(event_id_variant)
			_require_event(event_id, "backflow_events.forced_events_by_day.%s" % day_key)
			if not resolutions.has(event_id):
				failures.append("backflow forced event has no resolution: %s" % event_id)
	for event_id_variant in _ensure_array(data.backflow_events.get("forced_events", [])):
		var event_id = str(event_id_variant)
		_require_event(event_id, "backflow_events.forced_events")
		if not resolutions.has(event_id):
			failures.append("backflow fallback forced event has no resolution: %s" % event_id)

func _check_boss_route_refs() -> void:
	var routes = _ensure_dict(data.ending_rules.get("routes", {}))
	for route_id_variant in routes.keys():
		var route_id = str(route_id_variant)
		var route = _ensure_dict(routes.get(route_id, {}))
		if route_id == "normal":
			var normal_ending = str(route.get("ending", ""))
			if normal_ending == "" or not data.ending_texts.has(normal_ending):
				failures.append("ending route normal references missing ending: %s" % normal_ending)
			if int(route.get("backflow_max", -1)) < 0:
				failures.append("ending route normal has invalid backflow_max")
			if int(route.get("retire_max", -1)) < 0:
				failures.append("ending route normal has invalid retire_max")
			continue
		var boss_id = str(route.get("boss_id", ""))
		if boss_id == "" or not data.bosses_by_id.has(boss_id):
			failures.append("ending_rules route references missing boss_id: %s" % boss_id)
			continue
		var boss = _ensure_dict(data.bosses_by_id.get(boss_id, {}))
		if str(boss.get("final_route", "")) != route_id:
			failures.append("ending route %s references boss %s with final_route=%s" % [route_id, boss_id, str(boss.get("final_route", ""))])
		if str(boss.get("tier", "")) != "final":
			failures.append("ending route %s boss is not final tier: %s" % [route_id, boss_id])
		if int(route.get("backflow_max", -1)) < 0:
			failures.append("ending route %s has invalid backflow_max" % route_id)
		if int(route.get("retire_max", -1)) < 0:
			failures.append("ending route %s has invalid retire_max" % route_id)
		for ending_key in ["win_ending", "loss_ending"]:
			var ending_id = str(route.get(ending_key, ""))
			if ending_id == "" or not data.ending_texts.has(ending_id):
				failures.append("ending route %s references missing %s: %s" % [route_id, ending_key, ending_id])
	if int(_ensure_dict(data.ending_rules.get("backflow", {})).get("bad_min", -1)) < 0:
		failures.append("ending_rules has invalid backflow.bad_min")
	var secret = _ensure_dict(data.ending_rules.get("secret_ending", {}))
	var secret_ending_id = str(secret.get("ending", ""))
	if secret_ending_id == "" or not data.ending_texts.has(secret_ending_id):
		failures.append("secret ending references missing ending: %s" % secret_ending_id)
	if int(secret.get("distortion_min", -1)) < 0 or int(secret.get("backflow_min", -1)) < 0:
		failures.append("secret ending has invalid thresholds")
	var required_secret_books = _ensure_array(secret.get("required_books", []))
	if required_secret_books.is_empty():
		failures.append("secret ending requires at least one book")
	for book_id_variant in required_secret_books:
		if not data.books.has(str(book_id_variant)):
			failures.append("secret ending references missing book: %s" % str(book_id_variant))
	var instant_endings = _ensure_dict(data.ending_rules.get("instant_endings", {}))
	for instant_id_variant in instant_endings.keys():
		var instant_id = str(instant_id_variant)
		var ending_id = str(_ensure_dict(instant_endings.get(instant_id, {})).get("ending", ""))
		if ending_id == "" or not data.ending_texts.has(ending_id):
			failures.append("instant ending %s references missing ending: %s" % [instant_id, ending_id])
	for ending_id_variant in data.ending_texts.keys():
		var ending_id = str(ending_id_variant)
		var ending = _ensure_dict(data.ending_texts.get(ending_id, {}))
		for required_key in ["title", "result_label", "result_reason", "text_file"]:
			if str(ending.get(required_key, "")).strip_edges() == "":
				failures.append("ending %s is missing %s" % [ending_id, required_key])

func _check_boss_action_refs() -> void:
	for boss_variant in data.bosses:
		var boss = _ensure_dict(boss_variant)
		var boss_id = str(boss.get("id", ""))
		var actions = _ensure_dict(boss.get("actions", {}))
		for phase_variant in _ensure_array(boss.get("phases", [])):
			var phase = _ensure_dict(phase_variant)
			for action_id_variant in _ensure_array(phase.get("pattern", [])):
				var action_id = str(action_id_variant)
				if action_id == "" or not actions.has(action_id):
					failures.append("boss %s phase %s references missing action: %s" % [boss_id, str(phase.get("id", "")), action_id])

func _check_card_targets() -> void:
	var allowed = {
		"actor": true,
		"none": true,
		"target": true,
		"all_enemies": true,
		"random_enemy": true,
		"front_enemy": true,
		"same_row": true,
		"back_enemy": true,
		"lowest_hp_enemy": true,
		"highest_attack_enemy": true
	}
	for card_variant in data.all_cards:
		var card = _ensure_dict(card_variant)
		var card_id = str(card.get("id", ""))
		var target = str(card.get("target", "actor"))
		if not allowed.has(target):
			failures.append("card %s has unsupported target: %s" % [card_id, target])
		for effect_variant in _ensure_array(card.get("effects", [])):
			var effect = _ensure_dict(effect_variant)
			var effect_target = str(effect.get("target", target))
			if not allowed.has(effect_target):
				failures.append("card %s has unsupported effect target: %s" % [card_id, effect_target])

func _check_encounter_templates() -> void:
	var allowed_rows = {"front": true, "back": true}
	var allowed_columns = {"left": true, "center": true, "right": true}
	for template_variant in data.encounter_templates:
		var template = _ensure_dict(template_variant)
		var template_id = str(template.get("id", ""))
		var kind = str(template.get("kind", "common"))
		var slots = _ensure_array(template.get("slots", []))
		if slots.size() > 5:
			failures.append("encounter template %s has more than 5 slots" % template_id)
		var seen_slots = {}
		var seen_row_columns = {}
		var row_counts = {"front": 0, "back": 0}
		for slot_variant in slots:
			var slot = _ensure_dict(slot_variant)
			var slot_index = int(slot.get("slot_index", -1))
			var row = str(slot.get("row", ""))
			var column = str(slot.get("column", ""))
			if slot_index < 0 or slot_index > 4:
				failures.append("encounter template %s has invalid slot_index: %d" % [template_id, slot_index])
			if seen_slots.has(slot_index):
				failures.append("encounter template %s duplicates slot_index: %d" % [template_id, slot_index])
			seen_slots[slot_index] = true
			if not allowed_rows.has(row):
				failures.append("encounter template %s has invalid row: %s" % [template_id, row])
			else:
				row_counts[row] = int(row_counts.get(row, 0)) + 1
			if not allowed_columns.has(column):
				failures.append("encounter template %s has invalid column: %s" % [template_id, column])
			var row_column = "%s/%s" % [row, column]
			if seen_row_columns.has(row_column):
				failures.append("encounter template %s duplicates row/column: %s" % [template_id, row_column])
			seen_row_columns[row_column] = true
			var combatant_id = str(slot.get("enemy_id", ""))
			_require_combatant(combatant_id, "encounter_templates.%s.enemy_id" % template_id)
			var combatant_tier = str(data.get_combatant(combatant_id).get("tier", ""))
			if combatant_tier != kind:
				failures.append("encounter template %s kind=%s cannot use %s tier=%s" % [template_id, kind, combatant_id, combatant_tier])
		if int(row_counts.get("front", 0)) > 3 or int(row_counts.get("back", 0)) > 2:
			failures.append("encounter template %s exceeds front 3 / back 2 capacity" % template_id)
		if kind == "boss" or kind == "final":
			var leader_count = 0
			for slot_variant in slots:
				if bool(_ensure_dict(slot_variant).get("leader", false)):
					leader_count += 1
			if leader_count != 1:
				failures.append("encounter template %s must have exactly one leader" % template_id)
		if kind == "final":
			if slots.size() != 3:
				failures.append("final encounter template %s must have three slots" % template_id)
			var front_count = 0
			var back_leader_count = 0
			for slot_variant in slots:
				var slot = _ensure_dict(slot_variant)
				if str(slot.get("row", "")) == "front" and not bool(slot.get("leader", false)):
					front_count += 1
				if str(slot.get("row", "")) == "back" and bool(slot.get("leader", false)):
					back_leader_count += 1
			if front_count != 2 or back_leader_count != 1:
				failures.append("final encounter template %s must use two front adds and one back leader" % template_id)

func _check_encounter_template_startup() -> void:
	for template_variant in data.encounter_templates:
		var template = _ensure_dict(template_variant)
		var template_id = str(template.get("id", ""))
		if template_id == "":
			continue
		var state = RunState.new()
		var director = RunDirector.new()
		director.setup(state, 1, false)
		director.begin_new_run(false)
		director.debug_start_encounter_template(template_id)
		if state.phase != "battle":
			failures.append("encounter template %s failed to start battle" % template_id)
			continue
		var enemies = _ensure_array(state.battle.get("enemies", []))
		if enemies.is_empty() or enemies.size() > 5:
			failures.append("encounter template %s produced invalid enemy count: %d" % [template_id, enemies.size()])
		var seen_slots = {}
		for enemy_state_variant in enemies:
			var enemy_state = _ensure_dict(enemy_state_variant)
			var slot_index = int(enemy_state.get("slot_index", -1))
			if slot_index < 0 or slot_index > 4:
				failures.append("encounter template %s produced invalid slot_index: %d" % [template_id, slot_index])
			if seen_slots.has(slot_index):
				failures.append("encounter template %s produced duplicate slot_index: %d" % [template_id, slot_index])
			seen_slots[slot_index] = true
			if str(enemy_state.get("row", "")) == "" or str(enemy_state.get("column", "")) == "":
				failures.append("encounter template %s produced enemy without row/column" % template_id)

func _check_encounter_template_gates() -> void:
	var common_days = {}
	for template_id_variant in data.encounter_template_gates.keys():
		var template_id = str(template_id_variant)
		if not data.encounter_templates_by_id.has(template_id):
			failures.append("encounter template gate references missing template %s" % template_id)
		var gate = _ensure_dict(data.encounter_template_gates.get(template_id, {}))
		if int(gate.get("min_day", 1)) < 1 or int(gate.get("min_power_cards", 0)) < 0:
			failures.append("encounter template gate has invalid bounds: %s" % template_id)
		var seen_days = {}
		for day_variant in _ensure_array(gate.get("days", [])):
			var day = int(day_variant)
			if day < 1 or day > 7:
				failures.append("encounter template gate has invalid day %d: %s" % [day, template_id])
			if seen_days.has(day):
				failures.append("encounter template gate duplicates day %d: %s" % [day, template_id])
			seen_days[day] = true
			if data.encounter_templates_by_id.has(template_id):
				var template = _ensure_dict(data.encounter_templates_by_id.get(template_id, {}))
				if str(template.get("kind", "common")) == "common":
					common_days[day] = int(common_days.get(day, 0)) + 1
	for day in range(1, 8):
		if int(common_days.get(day, 0)) <= 0:
			failures.append("no common encounter templates are available on day %d" % day)

func _check_all_payload_refs() -> void:
	var payloads = [
		{"label": "cards", "value": data.cards},
		{"label": "curses", "value": data.curses},
		{"label": "relics", "value": data.relics},
		{"label": "events_day", "value": data.day_events},
		{"label": "events_night", "value": data.night_events},
		{"label": "enemies", "value": data.enemies},
		{"label": "encounter_templates", "value": data.encounter_templates},
		{"label": "bosses", "value": data.bosses},
		{"label": "backflow_events", "value": data.backflow_events},
		{"label": "ending_rules", "value": data.ending_rules},
		{"label": "memory_choices", "value": data.memory_choices},
		{"label": "day_schedule", "value": data.day_schedule},
		{"label": "fixed_day_night_events", "value": data.fixed_day_night_events},
		{"label": "books", "value": data.books},
		{"label": "run_config", "value": data.run_config}
	]
	for payload in payloads:
		_walk_refs(payload["value"], str(payload["label"]))

func _walk_refs(value, path: String) -> void:
	match typeof(value):
		TYPE_DICTIONARY:
			var dict = _ensure_dict(value)
			_check_ref_dict(dict, path)
			for key_variant in dict.keys():
				var key = str(key_variant)
				_walk_refs(dict[key_variant], "%s.%s" % [path, key])
		TYPE_ARRAY:
			var items = _ensure_array(value)
			for i in range(items.size()):
				_walk_refs(items[i], "%s[%d]" % [path, i])

func _check_ref_dict(dict: Dictionary, path: String) -> void:
	if path.contains(".specials[") and dict.has("id"):
		var special_id = str(dict.get("id", ""))
		if not implemented_enemy_specials.has(special_id):
			failures.append("%s uses unimplemented enemy special: %s" % [path, special_id])
		elif special_id == "reflect_charge":
			if not dict.has("charge_on_attack") or int(dict.get("charge_on_attack", 0)) <= 0:
				failures.append("%s reflect_charge requires positive charge_on_attack" % path)
	if dict.has("op"):
		var op = str(dict.get("op", ""))
		if not implemented_effect_ops.has(op):
			failures.append("%s uses unimplemented effect op: %s" % [path, op])
		_check_effect_contract(dict, path, op)
	if dict.has("target"):
		var target = str(dict.get("target", ""))
		if target != "" and not implemented_effect_targets.has(target):
			failures.append("%s uses unimplemented effect target: %s" % [path, target])
	if dict.has("buff_id"):
		var buff_id = str(dict.get("buff_id", ""))
		if not implemented_buff_ids.has(buff_id):
			failures.append("%s uses unimplemented buff_id: %s" % [path, buff_id])
	if dict.has("mod"):
		var mod_id = str(dict.get("mod", ""))
		if not implemented_card_mods.has(mod_id):
			failures.append("%s uses unimplemented card mod: %s" % [path, mod_id])
	if dict.has("card_id"):
		_require_card(str(dict.get("card_id", "")), "%s.card_id" % path)
	if dict.has("get_card"):
		_require_card(str(dict.get("get_card", "")), "%s.get_card" % path)
	if dict.has("relic_id"):
		_require_relic(str(dict.get("relic_id", "")), "%s.relic_id" % path)
	if dict.has("boss_id"):
		_require_boss(str(dict.get("boss_id", "")), "%s.boss_id" % path)
	if dict.has("status"):
		_require_status(str(dict.get("status", "")), "%s.status" % path)
	if dict.has("enemy_id"):
		_require_combatant(str(dict.get("enemy_id", "")), "%s.enemy_id" % path)
	if dict.has("next_event_id"):
		var next_event_id = str(dict.get("next_event_id", ""))
		if next_event_id != "" and next_event_id != "<null>":
			_require_event(next_event_id, "%s.next_event_id" % path)

func _check_effect_contract(effect: Dictionary, path: String, op: String) -> void:
	var numeric_key = ""
	match op:
		"base_energy_add", "block_add", "distortion_add", "distortion_sub", "draw", "energy_add", "hp_damage", "hp_heal", "max_hp_add", "mp_add", "pressure_add", "st_add", "st_sub":
			numeric_key = "amount"
		"hand_discard_random", "card_upgrade":
			numeric_key = "count"
		"status_add", "status_remove":
			numeric_key = "stacks"
	if numeric_key != "":
		if not effect.has(numeric_key):
			failures.append("%s op=%s is missing %s" % [path, op, numeric_key])
		elif typeof(effect.get(numeric_key)) != TYPE_INT and typeof(effect.get(numeric_key)) != TYPE_FLOAT:
			failures.append("%s op=%s has non-numeric %s" % [path, op, numeric_key])
	if (op == "status_add" or op == "status_remove") and str(effect.get("status", "")) == "":
		failures.append("%s op=%s is missing status" % [path, op])
	if op == "card_add":
		if str(effect.get("card_id", "")) == "":
			failures.append("%s op=card_add is missing card_id" % path)
		if effect.has("count") and typeof(effect.get("count")) != TYPE_INT and typeof(effect.get("count")) != TYPE_FLOAT:
			failures.append("%s op=card_add has non-numeric count" % path)
	if op == "buff_add" and str(effect.get("buff_id", "")) == "":
		failures.append("%s op=buff_add is missing buff_id" % path)

func _require_card(card_id: String, path: String) -> void:
	if card_id == "":
		return
	if not data.cards_by_id.has(card_id):
		failures.append("%s references missing card_id: %s" % [path, card_id])

func _require_relic(relic_id: String, path: String) -> void:
	if relic_id == "":
		return
	if data.relics_by_id.has(relic_id):
		return
	if allowed_missing_relics.has(relic_id):
		warnings.append("%s references known unresolved relic_id: %s" % [path, relic_id])
		return
	failures.append("%s references missing relic_id: %s" % [path, relic_id])

func _require_boss(boss_id: String, path: String) -> void:
	if boss_id == "":
		return
	if not data.bosses_by_id.has(boss_id):
		failures.append("%s references missing boss_id: %s" % [path, boss_id])

func _require_combatant(combatant_id: String, path: String) -> void:
	if combatant_id == "":
		failures.append("%s is empty" % path)
		return
	if data.get_combatant(combatant_id).is_empty():
		failures.append("%s references missing combatant: %s" % [path, combatant_id])

func _require_enemy(enemy_id: String, path: String) -> void:
	if enemy_id == "":
		return
	if data.get_enemy(enemy_id).is_empty():
		failures.append("%s references missing enemy_id: %s" % [path, enemy_id])

func _require_event(event_id: String, path: String) -> void:
	if event_id == "":
		return
	if not data.events_by_id.has(event_id):
		failures.append("%s references missing event_id: %s" % [path, event_id])

func _require_status(status_id: String, path: String) -> void:
	if status_id == "":
		return
	if statuses.has(status_id) or pseudo_statuses.has(status_id):
		return
	failures.append("%s references missing status: %s" % [path, status_id])

func _load_json(path: String):
	if not FileAccess.file_exists(path):
		failures.append("Missing JSON file: %s" % path)
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed == null:
		failures.append("Failed to parse JSON: %s" % path)
		return {}
	return parsed

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
