extends SceneTree

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")
const SaveManager = preload("res://scripts/core/save_manager.gd")
const FICTION_DISTORTION_RESERVE = 12

var state
var director
var save_manager

var steps = 0
var did_reload = false
var battle_count = 0
var battle_turn_total = 0
var battle_turn_max = 0
var in_battle = false
var current_battle_peak_turn = 0
var current_battle_info = {}
var current_battle_start_hp = 0
var current_battle_min_hp = 0
var battle_turns_by_enemy = {}
var battle_stats_by_template = {}
var battle_kinds = {}
var boss_names = []
var last_retire_count = 0
var sim_seed = 1337
var sim_slot = 80
var sim_loop_index = 0
var sim_run_mode = "hard"
var verify_reload = true
var print_battle_log = false
var battle_only_id = ""
var skip_tutorial = false
var print_final_log = false
var route_target = ""
var print_battle_trace = false
var encounter_template_id = ""
var encounter_day = 0
var print_run_log = false
var ai_profile = "optimal"
var card_presented = {}
var card_picked = {}
var card_played = {}
var power_activation_turn_total = {}
var power_activation_count = {}
var relic_trigger_count = {}
var relic_effect_total = {}
var phase_steps = {}
var started_at_msec = 0

func _init() -> void:
	started_at_msec = Time.get_ticks_msec()
	sim_seed = int(OS.get_environment("COGAME_SIM_SEED")) if OS.has_environment("COGAME_SIM_SEED") else 1337
	if OS.has_environment("COGAME_SIM_SLOT"):
		sim_slot = int(OS.get_environment("COGAME_SIM_SLOT"))
	if sim_slot <= SaveManager.SLOT_COUNT or sim_slot > SaveManager.MAX_SLOT_ID:
		push_error("Simulation requires a non-player save slot")
		quit(1)
		return
	var user_root = OS.get_environment("COGAME_SIM_USER_ROOT")
	if user_root != "" and not OS.get_user_data_dir().simplify_path().begins_with(user_root.simplify_path() + "/"):
		push_error("Godot did not isolate the simulation save directory")
		quit(1)
		return
	save_manager = SaveManager.new()
	sim_loop_index = int(OS.get_environment("COGAME_SIM_LOOP_INDEX")) if OS.has_environment("COGAME_SIM_LOOP_INDEX") else 0
	sim_run_mode = OS.get_environment("COGAME_SIM_RUN_MODE").strip_edges().to_lower() if OS.has_environment("COGAME_SIM_RUN_MODE") else "hard"
	if not sim_run_mode in ["normal", "hard"]:
		sim_run_mode = "hard"
	verify_reload = OS.get_environment("COGAME_SIM_VERIFY_RELOAD") != "0" if OS.has_environment("COGAME_SIM_VERIFY_RELOAD") else true
	print_battle_log = OS.get_environment("COGAME_SIM_BATTLE_LOG") == "1" if OS.has_environment("COGAME_SIM_BATTLE_LOG") else false
	battle_only_id = OS.get_environment("COGAME_SIM_BATTLE_ONLY_ID") if OS.has_environment("COGAME_SIM_BATTLE_ONLY_ID") else ""
	skip_tutorial = OS.get_environment("COGAME_SIM_SKIP_TUTORIAL") == "1" if OS.has_environment("COGAME_SIM_SKIP_TUTORIAL") else false
	print_final_log = OS.get_environment("COGAME_SIM_FINAL_LOG") == "1" if OS.has_environment("COGAME_SIM_FINAL_LOG") else false
	route_target = OS.get_environment("COGAME_SIM_ROUTE_TARGET").strip_edges().to_lower() if OS.has_environment("COGAME_SIM_ROUTE_TARGET") else ""
	print_battle_trace = OS.get_environment("COGAME_SIM_BATTLE_TRACE") == "1" if OS.has_environment("COGAME_SIM_BATTLE_TRACE") else false
	encounter_template_id = OS.get_environment("COGAME_SIM_ENCOUNTER_TEMPLATE_ID") if OS.has_environment("COGAME_SIM_ENCOUNTER_TEMPLATE_ID") else ""
	encounter_day = int(OS.get_environment("COGAME_SIM_ENCOUNTER_DAY")) if OS.has_environment("COGAME_SIM_ENCOUNTER_DAY") else 0
	print_run_log = OS.get_environment("COGAME_SIM_RUN_LOG") == "1" if OS.has_environment("COGAME_SIM_RUN_LOG") else false
	ai_profile = OS.get_environment("COGAME_SIM_AI_PROFILE").strip_edges().to_lower() if OS.has_environment("COGAME_SIM_AI_PROFILE") else "optimal"
	if not ["beginner", "balanced", "optimal"].has(ai_profile):
		ai_profile = "optimal"
	save_manager.delete_save(sim_slot)
	_boot_fresh(sim_seed)
	_run()

func _boot_fresh(seed: int) -> void:
	state = RunState.new()
	director = RunDirector.new()
	director.setup(state, sim_slot, false)
	director.rng.seed = seed
	if sim_loop_index > 0:
		director.loop_index = sim_loop_index
	director.begin_new_run(not skip_tutorial, false, sim_run_mode)
	if encounter_template_id != "":
		_start_template_only()
	elif battle_only_id != "":
		_start_battle_only()
	director.save_run()

func _run() -> void:
	if battle_only_id != "" or encounter_template_id != "":
		_run_battle_only()
		return
	while state.phase != "ended" and steps < 5000:
		steps += 1
		phase_steps[state.phase] = int(phase_steps.get(state.phase, 0)) + 1
		_track_retire_count()
		_track_battle_phase()
		if verify_reload and not did_reload and (steps > 40 and (state.phase == "battle" or state.day >= 3)):
			_verify_save_reload()
		_match_phase()
		director.save_run()
	_track_battle_phase(true)
	_track_retire_count()
	if state.phase != "ended":
		push_error("Simulation did not finish within step budget")
		quit(1)
	_print_summary()
	quit()

func _run_battle_only() -> void:
	while state.phase == "battle" and steps < 2000:
		steps += 1
		_track_retire_count()
		_track_battle_phase()
		_print_battle_trace("before")
		var choice = _choose_battle_action()
		if choice["cmd"] == "card":
			_print_battle_trace("play", choice)
			_track_card_play(int(choice["index"]))
			director.play_battle_card(choice["index"])
		else:
			_print_battle_trace("end", choice)
			director.end_battle_turn()
	_track_battle_phase(true)
	_track_retire_count()
	if state.phase == "battle":
		push_error("Battle-only simulation did not finish within step budget: %s" % battle_only_id)
		quit(1)
	_print_summary()
	quit()

func _start_battle_only() -> void:
	var enemy = _find_battle_only_enemy(battle_only_id)
	if enemy.is_empty():
		push_error("Battle-only enemy not found: %s" % battle_only_id)
		quit(1)
	var kind = _battle_only_kind(enemy)
	state.day = _battle_only_day(enemy, kind)
	state.hp = state.max_hp
	director._start_battle(kind, enemy)

func _start_template_only() -> void:
	var template = director.data.get_encounter_template(encounter_template_id)
	if template.is_empty():
		push_error("Encounter template not found: %s" % encounter_template_id)
		quit(1)
		return
	state.day = encounter_day if encounter_day > 0 else 3
	state.hp = state.max_hp
	director.debug_start_encounter_template(encounter_template_id)
	if state.phase != "battle":
		push_error("Encounter template did not start battle: %s" % encounter_template_id)
		quit(1)

func _find_battle_only_enemy(enemy_id: String) -> Dictionary:
	for enemy_variant in director.data.enemies:
		var enemy = _ensure_dict(enemy_variant)
		if str(enemy.get("id", "")) == enemy_id:
			return enemy.duplicate(true)
	if director.data.bosses_by_id.has(enemy_id):
		return _ensure_dict(director.data.bosses_by_id[enemy_id]).duplicate(true)
	return {}

func _battle_only_kind(enemy: Dictionary) -> String:
	var enemy_id = str(enemy.get("id", ""))
	if enemy_id.begins_with("boss7_") or str(enemy.get("final_route", "")) != "":
		return "final"
	if str(enemy.get("tier", "")) == "boss" or int(enemy.get("boss_day_pool", 0)) > 0:
		return "boss"
	return str(enemy.get("tier", "common"))

func _battle_only_day(enemy: Dictionary, kind: String) -> int:
	if kind == "final":
		return 7
	if kind == "boss":
		return int(enemy.get("boss_day_pool", 2))
	return 7 if kind == "elite" else 1

func _match_phase() -> void:
	match state.phase:
		"event":
			var event_choice = _choose_event_choice()
			_print_choice_trace("event", str(_ensure_dict(state.current_event).get("id", "")), str(event_choice))
			director.resolve_event_choice(event_choice)
		"day":
			var day_action = _choose_day_action()
			_print_choice_trace("day", "", day_action)
			director.perform_day_action(day_action)
		"shop":
			var shop_action = _choose_shop_action()
			_print_choice_trace("shop", "", shop_action)
			director.resolve_shop(shop_action)
		"night_map":
			var night_index = _choose_night_node()
			if print_final_log and _night_node_kind(night_index) == "final":
				_print_final_choice_row()
			_print_choice_trace("night", _night_node_kind(night_index), str(night_index))
			director.enter_night_node(night_index)
		"rest":
			director.resolve_rest(_choose_rest_action())
		"final_choice":
			if print_final_log:
				_print_final_choice_row()
			director.resolve_final_choice(true)
		"battle":
			_print_battle_trace("before")
			var choice = _choose_battle_action()
			if choice["cmd"] == "card":
				_print_battle_trace("play", choice)
				_track_card_play(int(choice["index"]))
				director.play_battle_card(choice["index"])
			else:
				_print_battle_trace("end", choice)
				director.end_battle_turn()
		"card_reward":
			var reward_index = _choose_card_reward()
			_track_card_reward(-1 if _should_skip_card_reward(reward_index) else reward_index)
			if _should_skip_card_reward(reward_index):
				director.skip_card_reward()
			else:
				director.choose_card_reward(reward_index)
		"relic_reward":
			director.choose_relic_reward(_choose_relic_reward())
		"card_delete":
			director.choose_card_delete(_choose_delete_choice()) if state.pending_delete_choices.size() > 0 else director.cancel_card_delete()
		"card_upgrade":
			if state.pending_upgrade_choices.is_empty():
				push_error("Card upgrade phase has no choices")
				quit(1)
			else:
				director.choose_card_upgrade(0)
		"memory_choice":
			var memory_choice = _choose_memory_choice()
			_print_choice_trace("memory", str(_ensure_dict(state.pending_memory_boss).get("id", "")), memory_choice)
			director.resolve_memory_choice(memory_choice)
		"ended":
			return
		_:
			push_error("Unhandled phase: %s" % state.phase)
			quit(1)

func _print_choice_trace(kind: String, context: String, choice: String) -> void:
	if not print_run_log:
		return
	print("choice_row\t%d\t%d\t%d\t%d\t%s\t%s\t%s\t%s\t%d\t%d\t%d\t%d\t%d" % [
		sim_seed,
		steps,
		state.day,
		state.loop_index,
		state.phase,
		kind,
		context,
		choice,
		state.hp,
		state.mp,
		state.st,
		state.touch_count,
		state.retire_count
	])

func _verify_save_reload() -> void:
	director.save_run()
	var snapshot = {
		"day": state.day,
		"phase": state.phase,
		"loop_index": state.loop_index,
		"hp": state.hp,
		"deck_size": state.deck.size(),
		"battle": state.battle.duplicate(true)
	}
	var reloaded_state = RunState.new()
	var reloaded_director = RunDirector.new()
	reloaded_director.setup(reloaded_state, sim_slot, true)
	if reloaded_state.day != snapshot["day"] or reloaded_state.phase != snapshot["phase"] or reloaded_state.loop_index != snapshot["loop_index"] or reloaded_state.hp != snapshot["hp"] or reloaded_state.deck.size() != snapshot["deck_size"]:
		push_error("Save reload mismatch: expected day=%s phase=%s loop=%s hp=%s deck=%s, got day=%s phase=%s loop=%s hp=%s deck=%s" % [
			str(snapshot["day"]),
			str(snapshot["phase"]),
			str(snapshot["loop_index"]),
			str(snapshot["hp"]),
			str(snapshot["deck_size"]),
			str(reloaded_state.day),
			str(reloaded_state.phase),
			str(reloaded_state.loop_index),
			str(reloaded_state.hp),
			str(reloaded_state.deck.size())
		])
		quit(1)
		return
	if snapshot["phase"] == "battle" and reloaded_state.battle.is_empty():
		push_error("Battle state was not restored")
		quit(1)
		return
	state = reloaded_state
	director = reloaded_director
	did_reload = true
	print("Reload check: ok at step %d day %d phase %s" % [steps, state.day, state.phase])

func _choose_day_action() -> String:
	if route_target == "true":
		if not bool(state.flags.get("run_book_key_complete", false)) and not _tutorial_day_action_locked("book") and not state.day_actions_used.has("book"):
			return "book"
		return _choose_scored_day_action()
	if route_target == "fiction":
		return _choose_scored_day_action()
	return _choose_default_day_action()

func _choose_scored_day_action() -> String:
	var options = ["book", "chores", "walk", "nap", "shop"]
	var best_action = "walk"
	var best_score = -100000
	for action in options:
		if not state.day_actions_used.has(action):
			if _tutorial_day_action_locked(action):
				continue
			if action == "shop" and state.mp < 2:
				continue
			var score = _score_day_action(action)
			if score > best_score:
				best_score = score
				best_action = action
	return best_action

func _choose_default_day_action() -> String:
	var options = ["book", "chores", "walk", "nap", "shop"]
	for action in options:
		if not state.day_actions_used.has(action):
			if _tutorial_day_action_locked(action):
				continue
			if action == "shop" and state.mp < 2:
				continue
			return action
	return "walk"

func _score_day_action(action: String) -> int:
	var score = 0
	match action:
		"book":
			score += _score_book_day_action()
		"nap":
			score += 18
			score += 120 if _route_target_needs_mp() else 0
			score += 60 if _route_target_needs_st_safety() else 0
			score += 35 if float(state.hp) / float(max(1, state.max_hp)) < 0.65 else 0
			score -= 40 if route_target == "fiction" and state.distortion < FICTION_DISTORTION_RESERVE and not _route_target_needs_mp() else 0
		"shop":
			score += -80 if _route_target_needs_mp() else 18
			score += 25 if _deck_curse_count() > 0 else 0
			score += 10 if state.mp >= 8 else 0
			score -= 25 if route_target == "fiction" and state.distortion < FICTION_DISTORTION_RESERVE else 0
		"walk":
			score += 34
			score += 60 if route_target == "fiction" and state.distortion < FICTION_DISTORTION_RESERVE else 0
			score -= 20 if route_target == "true" and state.st >= 70 else 0
		"chores":
			score += 32
			score += 45 if route_target == "fiction" and state.distortion < FICTION_DISTORTION_RESERVE else 0
			score -= 18 if route_target == "true" and state.st >= 70 else 0
	score += _route_progress_score() / 20
	return score

func _score_book_day_action() -> int:
	if route_target == "true":
		if not bool(state.flags.get("run_book_key_complete", false)):
			return 1000
		if not bool(state.flags.get("run_book_sleep_complete", false)) and (state.mp < 90 or state.distortion > 3):
			return 650
		return -30
	if route_target == "fiction":
		if not bool(state.flags.get("run_book_mirror_complete", false)):
			return 1000
		if state.distortion < FICTION_DISTORTION_RESERVE:
			return -20
		return 10
	if not bool(state.flags.get("run_book_sleep_complete", false)):
		return 60
	return 15

func _tutorial_day_action_locked(action: String) -> bool:
	if state.loop_index != 1:
		return false
	match action:
		"book":
			return state.day < 2
		"shop":
			return state.day < 3
	return false

func _choose_shop_action() -> String:
	if route_target == "fiction" and _route_target_needs_mp() and _deck_curse_count() == 0:
		return "leave"
	var best_relic_index = -1
	var best_relic_score = -100000
	for i in range(state.shop_relic_offers.size()):
		var relic = state.shop_relic_offers[i]
		if relic.is_empty():
			continue
		var cost = director.shop_relic_cost(relic)
		if cost > state.mp:
			continue
		if route_target == "fiction" and state.mp - cost < _route_mp_reserve():
			continue
		var score = _score_relic(relic)
		if score > best_relic_score:
			best_relic_score = score
			best_relic_index = i
	if best_relic_index >= 0 and best_relic_score >= 8:
		return "buy_relic_%d" % best_relic_index
	if director.can_use_shop_remove():
		var curses = 0
		for card in state.deck:
			if str(card.get("rarity", "")) == "curse" or str(card.get("type", "")) == "curse":
				curses += 1
		var remove_cost = director.shop_remove_cost()
		if curses > 0 and remove_cost <= state.mp:
			if route_target == "fiction" and state.mp - remove_cost < _route_mp_reserve():
				return "leave"
			return "remove"
	var best_card_index = -1
	var best_card_score = -100000
	for i in range(state.shop_card_offers.size()):
		var card = state.shop_card_offers[i]
		if card.is_empty():
			continue
		var cost = director.shop_card_cost(card)
		if cost > state.mp:
			continue
		if route_target == "fiction" and state.mp - cost < _route_mp_reserve():
			continue
		var score = _score_card(card) - (cost * 2)
		if score > best_card_score:
			best_card_score = score
			best_card_index = i
	if best_card_index >= 0 and best_card_score >= 1:
		return "buy_card_%d" % best_card_index
	return "leave"

func _choose_night_node() -> int:
	var available = _available_night_nodes()
	if available.is_empty():
		return max(state.current_node_index, 0)
	var best_index = int(available[0])
	var best_score = -100000
	for index_variant in available:
		var index = int(index_variant)
		var node = state.night_nodes[index]
		var score = _score_night_node(node)
		if score > best_score:
			best_score = score
			best_index = index
	return best_index

func _available_night_nodes() -> Array:
	var result = []
	var seen = {}
	for index_variant in state.night_frontier:
		var index = int(index_variant)
		if index >= 0 and index < state.night_nodes.size() and not seen.has(index):
			result.append(index)
			seen[index] = true
	if result.is_empty():
		for i in range(state.night_nodes.size()):
			var node = state.night_nodes[i]
			if bool(node.get("available", false)) and not seen.has(i):
				result.append(i)
				seen[i] = true
	if result.is_empty() and state.current_node_index >= 0 and state.current_node_index < state.night_nodes.size():
		result.append(state.current_node_index)
	return result

func _night_node_kind(index: int) -> String:
	if index < 0 or index >= state.night_nodes.size():
		return ""
	return str(state.night_nodes[index].get("kind", ""))

func _score_night_node(node: Dictionary) -> int:
	var hp_ratio = float(state.hp) / float(max(1, state.max_hp))
	var kind = str(node.get("kind", "event"))
	var score = 40
	match kind:
		"final":
			score = 300
		"boss":
			score = 220
		"elite", "elite_option":
			score = 90 if hp_ratio >= 0.68 else -20
		"rest":
			score = 120 if hp_ratio <= 0.55 else 35
		"event":
			score = 75 if hp_ratio < 0.7 else 65
		"combat":
			score = 60 if hp_ratio >= 0.4 else 20
	if route_target == "true":
		if kind == "rest":
			score += 80 if hp_ratio <= 0.8 else 30
		elif kind == "event":
			score += 10
		elif kind == "elite" or kind == "elite_option":
			score -= 35
	elif route_target == "fiction":
		if kind == "event":
			score += 20
		elif kind == "elite" or kind == "elite_option":
			score -= 10
		elif kind == "rest":
			score += 25 if hp_ratio <= 0.55 else -10
	if state.retire_count >= 2:
		if kind == "elite" or kind == "elite_option":
			score -= 220
		elif kind == "combat":
			score -= 50
		elif kind == "rest":
			score += 50
	return score

func _choose_rest_action() -> String:
	var removable_curses = 0
	for card in state.deck:
		if str(card.get("rarity", "")) == "curse" or str(card.get("type", "")) == "curse":
			removable_curses += 1
	var hp_ratio = float(state.hp) / float(max(1, state.max_hp))
	if route_target in ["true", "fiction"] and hp_ratio < 0.82:
		return "heal"
	if hp_ratio < 0.55:
		return "heal"
	if removable_curses > 0:
		return "delete"
	return "card"

func _choose_event_choice() -> int:
	var choices = state.current_event.get("choices", [])
	var best_index = 0
	var best_score = -100000
	for i in range(choices.size()):
		var score = _score_effects(choices[i].get("effects", [])) + _score_projected_route_after_effects(choices[i].get("effects", []))
		if score > best_score:
			best_score = score
			best_index = i
	return best_index

func _score_effects(effects: Array) -> int:
	var score = 0
	for effect in effects:
		match str(effect.get("op", "")):
			"hp_damage":
				var amount = int(effect.get("amount", 0))
				score -= amount * (18 if route_target == "true" else 10)
				if amount >= state.hp:
					score -= 10000
			"hp_heal":
				score += int(effect.get("amount", 0)) * 4
			"mp_add":
				score += int(effect.get("amount", 0)) * 5
			"distortion_add":
				var amount = int(effect.get("amount", 0))
				if route_target == "fiction":
					score += amount * 14
				elif route_target == "true":
					score -= amount * 14
				else:
					score -= amount * 6
			"distortion_sub":
				var amount = int(effect.get("amount", 0))
				if route_target == "fiction":
					score -= amount * 10
				elif route_target == "true":
					score += amount * 10
				else:
					score += amount * 6
			"st_sub":
				score += int(effect.get("amount", 0)) * 3
			"st_add":
				var amount = int(effect.get("amount", 0))
				score += amount if route_target == "fiction" else -amount * 2
			"pressure_add":
				var pressure_st = _pressure_to_st(int(effect.get("amount", 0)))
				score += pressure_st if route_target == "fiction" else -pressure_st * 2
			"flag_add":
				score += _score_route_flag(str(effect.get("flag_id", "")))
			"buff_add":
				score += 8
			"card_add":
				score += 12
			"card_upgrade":
				score += 14
			"queue_backflow_roll":
				score -= 12
	return score

func _score_projected_route_after_effects(effects: Array) -> int:
	var projected = _project_state_after_effects(effects)
	return _route_progress_score(projected)

func _project_state_after_effects(effects: Array) -> Dictionary:
	var projected = {
		"mp": state.mp,
		"st": state.st,
		"distortion": state.distortion,
		"touch_count": state.touch_count,
		"retire_count": state.retire_count,
		"book_key": bool(state.flags.get("run_book_key_complete", false)),
		"book_mirror": bool(state.flags.get("run_book_mirror_complete", false)),
		"book_sleep": bool(state.flags.get("run_book_sleep_complete", false))
	}
	for effect_variant in effects:
		var effect = _ensure_dict(effect_variant)
		match str(effect.get("op", "")):
			"mp_add":
				projected["mp"] = int(projected.get("mp", 0)) + int(effect.get("amount", 0))
			"distortion_add":
				projected["distortion"] = int(projected.get("distortion", 0)) + int(effect.get("amount", 0))
			"distortion_sub":
				projected["distortion"] = maxi(0, int(projected.get("distortion", 0)) - int(effect.get("amount", 0)))
			"pressure_add":
				projected["st"] = int(projected.get("st", 0)) + _pressure_to_st(int(effect.get("amount", 0)))
			"st_add":
				projected["st"] = int(projected.get("st", 0)) + int(effect.get("amount", 0))
			"st_sub":
				projected["st"] = maxi(0, int(projected.get("st", 0)) - int(effect.get("amount", 0)))
			"flag_add":
				match str(effect.get("flag_id", "")):
					"book_key":
						projected["book_key"] = true
					"book_mirror":
						projected["book_mirror"] = true
					"book_sleep":
						projected["book_sleep"] = true
	return projected

func _route_progress_score(projected: Dictionary = {}) -> int:
	if projected.is_empty():
		projected = _project_state_after_effects([])
	var mp = int(projected.get("mp", state.mp))
	var st = int(projected.get("st", state.st))
	var distortion = int(projected.get("distortion", state.distortion))
	var touch = int(projected.get("touch_count", state.touch_count))
	var retire = int(projected.get("retire_count", state.retire_count))
	if route_target == "true":
		var score = 0
		score += 260 if bool(projected.get("book_key", false)) else -500
		score += mini(touch, 2) * 180
		score -= max(0, distortion - 5) * 160
		score += max(0, 5 - distortion) * 12
		score += mini(mp, 90) * 3
		score -= max(0, 90 - mp) * 6
		score -= retire * 450
		score -= max(0, st - 70) * 8
		score -= max(0, st - 90) * 20
		return score
	if route_target == "fiction":
		var score = 0
		score += 220 if bool(projected.get("book_mirror", false)) else -350
		score += mini(distortion, FICTION_DISTORTION_RESERVE) * 95
		score -= max(0, FICTION_DISTORTION_RESERVE - distortion) * 140
		score += mini(mp, 55) * 3
		score -= max(0, 55 - mp) * 5
		score -= max(0, retire - 2) * 500
		score -= max(0, st - 95) * 6
		return score
	return 0

func _route_target_needs_st_safety() -> bool:
	return route_target == "true" and (state.st >= 65 or state.retire_count > 0)

func _route_target_needs_mp() -> bool:
	return route_target in ["true", "fiction"] and state.mp < _route_mp_reserve()

func _route_mp_reserve() -> int:
	if route_target == "true":
		return 100
	if route_target == "fiction":
		return 60
	return 0

func _deck_curse_count() -> int:
	var curses = 0
	for card in state.deck:
		if str(card.get("rarity", "")) == "curse" or str(card.get("type", "")) == "curse":
			curses += 1
	return curses

func _score_route_flag(flag_id: String) -> int:
	if route_target == "true":
		if flag_id == "book_key":
			return 1000 if not bool(state.flags.get("run_book_key_complete", false)) else -200
		if flag_id == "book_sleep":
			return 600 if not bool(state.flags.get("run_book_sleep_complete", false)) and (state.mp < 90 or state.distortion > 3) else 30
		if flag_id == "book_mirror":
			return -100
	if route_target == "fiction":
		if flag_id == "book_mirror":
			return 1000 if not bool(state.flags.get("run_book_mirror_complete", false)) else -200
		if flag_id == "book_key":
			return -20
		if flag_id == "book_sleep":
			return -40 if state.distortion < FICTION_DISTORTION_RESERVE else 10
	return 10

func _choose_card_reward() -> int:
	var best_index = 0
	var best_score = -100000
	for i in range(state.pending_card_choices.size()):
		var card = state.pending_card_choices[i]
		var score = _score_card(card)
		if score > best_score:
			best_score = score
			best_index = i
	return best_index

func _should_skip_card_reward(index: int) -> bool:
	if index < 0 or index >= state.pending_card_choices.size():
		return true
	var score = _score_card(_ensure_dict(state.pending_card_choices[index]))
	if route_target == "true" and state.deck.size() >= 30 and score < 34:
		return true
	if state.deck.size() >= 30 and score < (34 if ai_profile == "optimal" else 28):
		return true
	return false

func _choose_delete_choice() -> int:
	var best_index = 0
	var best_score = -100000
	for i in range(state.pending_delete_choices.size()):
		var deck_index = int(state.pending_delete_choices[i])
		var card = state.deck[deck_index]
		var score = 0
		if str(card.get("rarity", "")) == "curse":
			score += 1000
		if str(card.get("type", "")) == "curse":
			score += 1000
		score -= _score_card(card)
		if score > best_score:
			best_score = score
			best_index = i
	return best_index

func _choose_relic_reward() -> int:
	var best_index = 0
	var best_score = -100000
	for i in range(state.pending_relic_choices.size()):
		var relic = state.pending_relic_choices[i]
		var score = _score_relic(relic)
		if score > best_score:
			best_score = score
			best_index = i
	return best_index

func _choose_memory_choice() -> String:
	if route_target == "true":
		if state.touch_count < 2 and state.distortion <= 4:
			return "touch"
		return "seal"
	var choices = ["seal", "touch", "write"]
	var best_choice = choices[0]
	var best_score = -100000
	for choice_id in choices:
		var score = _score_memory_choice(choice_id)
		if score > best_score:
			best_score = score
			best_choice = choice_id
	return best_choice

func _score_memory_choice(choice_id: String) -> int:
	var effects = _memory_choice_effects(choice_id)
	var score = _score_projected_route_after_memory(effects)
	match choice_id:
		"seal":
			score += 180 if route_target == "true" and _route_target_needs_st_safety() else 0
			score += 40 if route_target == "" and state.distortion >= 8 else 0
		"touch":
			score += 520 if route_target == "true" and state.touch_count < 2 and state.st <= 80 and state.distortion <= 4 else 0
			score -= 220 if route_target == "fiction" else 0
		"write":
			score += 320 if route_target == "fiction" and state.distortion < FICTION_DISTORTION_RESERVE else 0
			score -= 180 if route_target == "true" else 0
	return score

func _memory_choice_effects(choice_id: String) -> Array:
	match choice_id:
		"seal":
			return [{"op": "st_sub", "amount": 20}, {"op": "mp_add", "amount": 5}]
		"touch":
			return [{"op": "st_add", "amount": 45}, {"op": "mp_add", "amount": 15}, {"op": "touch_add", "amount": 1}, {"op": "distortion_add", "amount": 1}]
		"write":
			return [{"op": "st_add", "amount": 15}, {"op": "mp_add", "amount": 10}, {"op": "distortion_add", "amount": 3}]
	return []

func _score_projected_route_after_memory(effects: Array) -> int:
	var projected = _project_state_after_effects(effects)
	for effect_variant in effects:
		var effect = _ensure_dict(effect_variant)
		if str(effect.get("op", "")) == "touch_add":
			projected["touch_count"] = int(projected.get("touch_count", state.touch_count)) + int(effect.get("amount", 0))
	return _route_progress_score(projected)

func _legacy_memory_choice() -> String:
	if state.distortion >= 8:
		return "seal"
	if state.touch_count < 2 and state.distortion <= 4:
		return "touch"
	if state.distortion <= 6 and state.mp < 95:
		return "write"
	return "write"

func _choose_battle_action() -> Dictionary:
	var hand = state.battle.get("hand", [])
	var energy = int(state.battle.get("energy", 0))
	if int(state.battle.get("played_this_turn", 0)) >= 12:
		return {"cmd": "end"}
	var intent = str(state.battle.get("next_intent", ""))
	var hp_ratio = float(state.hp) / float(max(1, state.max_hp))
	var uncovered_damage = maxi(0, _intent_damage(intent) - int(state.battle.get("player_block", 0)))
	var block_threshold = 14
	if ai_profile == "balanced":
		block_threshold = 12
	elif ai_profile == "beginner":
		block_threshold = 8
	if route_target == "true":
		block_threshold = mini(block_threshold, 8)
	elif route_target == "fiction":
		block_threshold = mini(block_threshold, 10)
	var need_block = uncovered_damage >= block_threshold or (uncovered_damage > 0 and hp_ratio <= 0.5)
	var best_index = -1
	var best_score = -100000
	for i in range(hand.size()):
		var card = hand[i]
		if bool(card.get("locked", false)):
			continue
		var cost = int(card.get("cost", -1))
		if cost < 0 or cost > energy:
			continue
		if _card_has_empty_group_target(card):
			continue
		if _card_uses_selected_enemy_target(card):
			var target_index = _best_direct_target_index(card)
			if target_index < 0:
				continue
		var score = _battle_card_score(card, need_block)
		if score > best_score:
			best_score = score
			best_index = i
	if best_index >= 0:
		_select_battle_target_for_card(hand[best_index])
		return {"cmd": "card", "index": best_index}
	return {"cmd": "end"}

func _card_uses_selected_enemy_target(card: Dictionary) -> bool:
	for effect in card.get("effects", []):
		if str(effect.get("target", "target")) == "target" and str(effect.get("op", "")) in ["hp_damage", "status_add", "status_remove", "buff_add"]:
			return true
	return false

func _card_has_empty_group_target(card: Dictionary) -> bool:
	for effect in card.get("effects", []):
		var target = str(effect.get("target", ""))
		if ["front_enemy", "same_row", "back_enemy"].has(target) and _estimated_target_rule_count(target) <= 0:
			return true
	return false

func _best_direct_target_index(card: Dictionary) -> int:
	var enemies = state.battle.get("enemies", [])
	if typeof(enemies) != TYPE_ARRAY or enemies.is_empty():
		return -1
	var best_index = -1
	var best_score = -999999
	for i in range(enemies.size()):
		var enemy_state = _ensure_dict(enemies[i])
		if not bool(enemy_state.get("alive", true)) or int(enemy_state.get("hp", 0)) <= 0:
			continue
		if director.enemy_target_blocked_reason(i, card) != "":
			continue
		if str(enemy_state.get("row", "")) == "back" and _living_enemy_count_in_row("front") > 0 and not bool(card.get("can_target_back_row", false)):
			continue
		var score = _enemy_target_priority(enemy_state)
		if score > best_score:
			best_score = score
			best_index = i
	return best_index

func _select_battle_target_for_card(card: Dictionary) -> void:
	if _card_uses_selected_enemy_target(card):
		var direct_index = _best_direct_target_index(card)
		if direct_index >= 0:
			director.select_enemy_target(direct_index)
		return
	var has_damage = false
	for effect in card.get("effects", []):
		if str(effect.get("op", "")) == "hp_damage":
			has_damage = true
			break
	if not has_damage:
		return
	var enemies = state.battle.get("enemies", [])
	if typeof(enemies) != TYPE_ARRAY or enemies.is_empty():
		return
	var best_index = -1
	var best_score = -999999
	for i in range(enemies.size()):
		var enemy_state = _ensure_dict(enemies[i])
		if not bool(enemy_state.get("alive", true)):
			continue
		var hp = int(enemy_state.get("hp", 0))
		if hp <= 0:
			continue
		var score = _enemy_target_priority(enemy_state)
		if score > best_score:
			best_score = score
			best_index = i
	if best_index >= 0:
		director.select_enemy_target(best_index)

func _enemy_target_priority(enemy_state: Dictionary) -> int:
	var enemy = _ensure_dict(enemy_state.get("data", {}))
	var score = 0
	match str(enemy_state.get("row", "")):
		"front":
			score += 45
		"back":
			score += 10
	var role = str(enemy.get("combat_role", ""))
	match role:
		"back_debuffer", "elite_back_debuffer", "back_disruptor":
			score += 70
		"back_support":
			score += 90
		"back_charger":
			score += 65
		"front_guard", "elite_front_guard":
			score += 50
	if role.contains("power_reactor"):
		score += 100 if _deck_type_count("power") > 0 else 35
	if role.contains("energy_disruptor") or role.contains("card_watcher") or role.contains("cadence_punisher"):
		score += 75
	score -= int(enemy_state.get("hp", 0))
	return score

func _battle_card_score(card: Dictionary, need_block: bool) -> int:
	var score = 0
	var hp_ratio = float(state.hp) / float(max(1, state.max_hp))
	if str(card.get("type", "")) == "power":
		if bool(_ensure_dict(card.get("power", {})).get("unique", false)) and _power_is_active(str(card.get("base_id", card.get("id", "")))):
			return -100000
		score += _power_card_score(card) * (2 if int(state.battle.get("turn", 1)) <= 2 else 1)
	for effect in card.get("effects", []):
		match str(effect.get("op", "")):
			"hp_damage":
				var amount = int(effect.get("amount", 0)) * int(effect.get("times", 1))
				if str(effect.get("target", "")) == "all_enemies":
					amount *= max(1, _living_enemy_count())
				elif str(effect.get("target", "")) == "random_enemy":
					amount *= 1
				elif ["front_enemy", "same_row", "back_enemy"].has(str(effect.get("target", ""))):
					amount *= max(1, _estimated_target_rule_count(str(effect.get("target", ""))))
				var damage_multiplier = 3 if not need_block else (1 if route_target == "true" else 2)
				if ai_profile == "balanced":
					damage_multiplier = 2 if not need_block else 1
				elif ai_profile == "beginner":
					damage_multiplier = 1
				if route_target == "fiction" and need_block:
					damage_multiplier = 1
				score += amount * damage_multiplier
			"block_add":
				var amount = int(effect.get("amount", 0))
				var block_multiplier = 6 if route_target == "true" and need_block else (4 if need_block else 2)
				if ai_profile == "balanced":
					block_multiplier = 4 if need_block else 2
				elif ai_profile == "beginner":
					block_multiplier = 2
				if route_target == "fiction" and need_block:
					block_multiplier = 8
				score += amount * block_multiplier
			"hp_heal":
				var amount = int(effect.get("amount", 0))
				score += amount * (10 if route_target == "fiction" and hp_ratio < 0.5 else 4)
			"draw":
				score += int(effect.get("amount", 0)) * 5
			"energy_add":
				score += int(effect.get("amount", 0)) * 6
			"status_add":
					var target = str(effect.get("target", ""))
					score += 7 * (max(1, _living_enemy_count()) if target == "all_enemies" else max(1, _estimated_target_rule_count(target)))
			"card_add":
				score += 4
			"buff_add":
				score += 5
	if route_target == "true":
		var backflow_limit = int(_ensure_dict(_ensure_dict(director.data.ending_rules.get("routes", {})).get("true", {})).get("backflow_max", 7))
		var projected_backflows = _projected_backflow_count_after_card(card)
		if projected_backflows > backflow_limit:
			score -= (projected_backflows - backflow_limit) * (180 if need_block else 1000)
		else:
			score -= _card_after_combat_st(card) * 2
	score += 4 if str(card.get("rarity", "")) == "memory" else 0
	score -= max(int(card.get("cost", 0)), 0)
	return score

func _card_after_combat_st(card: Dictionary) -> int:
	var result = 0
	var multiplier = max(1, int(director.data.backflow_events.get("pressure_to_st_multiplier", 6)))
	for effect_variant in _ensure_array(card.get("after_combat_effects", [])):
		var effect = _ensure_dict(effect_variant)
		match str(effect.get("op", "")):
			"pressure_add":
				result += int(effect.get("amount", 0)) * multiplier
			"st_add":
				result += int(effect.get("amount", 0))
	return result

func _projected_backflow_count_after_card(card: Dictionary) -> int:
	var projected_st = state.st
	var projected_count = state.backflow_total_count
	var multiplier = max(1, int(director.data.backflow_events.get("pressure_to_st_multiplier", 6)))
	var queued_effects = _ensure_array(state.battle.get("after_combat_effects", [])).duplicate(true)
	queued_effects.append_array(_ensure_array(card.get("after_combat_effects", [])))
	for effect_variant in queued_effects:
		var effect = _ensure_dict(effect_variant)
		match str(effect.get("op", "")):
			"pressure_add":
				projected_st += int(effect.get("amount", 0)) * multiplier
			"st_add":
				projected_st += int(effect.get("amount", 0))
			"queue_backflow_roll":
				projected_count += 1
	projected_count += maxi(0, projected_st) / 100
	return projected_count

func _score_card(card: Dictionary) -> int:
	var score = 0
	var attack_count = _deck_type_count("attack")
	var skill_count = _deck_type_count("skill")
	var attack_multiplier = 2 if attack_count <= skill_count else 1
	if ai_profile == "balanced":
		attack_multiplier = 1
	elif ai_profile == "beginner":
		attack_multiplier = 1
	score += {"common": 0, "uncommon": 4, "rare": 8, "memory": 10}.get(str(card.get("rarity", "common")), 0)
	if str(card.get("type", "")) == "power":
		score += _power_card_score(card) + (10 if _deck_type_count("power") < 3 else 0)
	elif str(card.get("type", "")) == "skill" and skill_count < attack_count:
		score += 12
	for effect in card.get("effects", []):
		match str(effect.get("op", "")):
			"hp_damage":
				var amount = int(effect.get("amount", 0)) * int(effect.get("times", 1))
				if str(effect.get("target", "")) == "all_enemies":
					amount *= 2
				score += amount * attack_multiplier
			"block_add":
				score += int(round(float(int(effect.get("amount", 0))) * 1.5))
			"draw":
				score += int(effect.get("amount", 0)) * 8
			"status_add":
				score += 8 if str(effect.get("target", "")) == "all_enemies" else 5
			"energy_add":
				score += 6
			"hp_heal":
				score += int(effect.get("amount", 0)) * 4
			"card_add":
				score += 4
			"buff_add":
				score += 5
	var target = str(card.get("target", ""))
	if ["same_row", "all_enemies", "back_enemy", "front_enemy"].has(target):
		score += 8
	score -= max(int(card.get("cost", 0)), 0)
	return score

func _power_card_score(card: Dictionary) -> int:
	var power = _ensure_dict(card.get("power", {}))
	var score = 0
	for key_variant in power.keys():
		var key = str(key_variant)
		if key == "unique":
			continue
		var value = int(power.get(key, 0))
		if key.contains("cadence") and not key.ends_with("draw"):
			continue
		if key == "base_energy_add":
			score += value * 30
		elif key == "on_activate_energy":
			score += value * 5
		elif key == "repeat_first_one_cost":
			score += value * 20
		elif key == "enemy_defeat_all_weak":
			score += value * 20
		elif key == "low_hp_once_draw":
			score += value * 5
		elif key == "low_hp_once_block":
			score += int(round(float(value) * 0.5))
		elif key == "card_block_amount":
			score += value * 4
		elif key == "first_attack_damage_add":
			score += value * 6
		elif key == "first_skill_block_add":
			score += value * 4
		elif key.contains("draw"):
			score += value * 20
		elif key.contains("energy"):
			score += value * 30
		elif key.contains("damage"):
			score += value * 3
		elif key.contains("block"):
			score += value * 2
		else:
			score += value * 3
	return score

func _power_is_active(card_id: String) -> bool:
	for card_variant in _ensure_array(state.battle.get("active_powers", [])):
		var active = _ensure_dict(card_variant)
		if str(active.get("base_id", active.get("id", ""))) == card_id:
			return true
	return false

func _deck_attack_density() -> float:
	if state.deck.is_empty():
		return 0.0
	var total_damage = 0
	for card_variant in state.deck:
		var card = _ensure_dict(card_variant)
		for effect_variant in card.get("effects", []):
			var effect = _ensure_dict(effect_variant)
			if str(effect.get("op", "")) == "hp_damage":
				total_damage += int(effect.get("amount", 0)) * int(effect.get("times", 1))
	return float(total_damage) / float(state.deck.size())

func _living_enemy_count() -> int:
	if state.phase != "battle":
		return 1
	var enemies = state.battle.get("enemies", [])
	if typeof(enemies) != TYPE_ARRAY or enemies.is_empty():
		return 1
	var count = 0
	for enemy_state_variant in enemies:
		var enemy_state = _ensure_dict(enemy_state_variant)
		if bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0:
			count += 1
	return max(1, count)

func _estimated_target_rule_count(target: String) -> int:
	var enemies = state.battle.get("enemies", [])
	if typeof(enemies) != TYPE_ARRAY or enemies.is_empty():
		return 1
	match target:
		"front_enemy":
			return _living_enemy_count_in_row("front")
		"same_row":
			var selected = int(state.battle.get("selected_enemy_index", 0))
			var selected_state = _ensure_dict(enemies[selected]) if selected >= 0 and selected < enemies.size() else {}
			return _living_enemy_count_in_row(str(selected_state.get("row", "front")))
		"back_enemy":
			return _living_enemy_count_in_row("back")
		_:
			return 1

func _living_enemy_count_in_row(row: String) -> int:
	var enemies = state.battle.get("enemies", [])
	if typeof(enemies) != TYPE_ARRAY:
		return 0
	var count = 0
	for enemy_state_variant in enemies:
		var enemy_state = _ensure_dict(enemy_state_variant)
		if str(enemy_state.get("row", "")) == row and bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0:
			count += 1
	return count

func _score_relic(relic: Dictionary) -> int:
	var score = {"common": 0, "uncommon": 4, "rare": 8, "boss": 10, "special": 6}.get(str(relic.get("rarity", "common")), 0)
	var passive = relic.get("passive", {})
	score += int(passive.get("battle_start_block_add", 0)) * 3
	score += int(passive.get("night_start_heal_add", 0)) * 3
	score += int(passive.get("card_reward_choice_add", 0)) * 12
	score += int(passive.get("common_win_mp_add", 0)) * 10
	score += int(passive.get("battle_win_mp_add", 0)) * 12
	score += int(passive.get("battle_end_heal_add", 0)) * 4
	score += int(passive.get("battle_end_mp_add", 0)) * 5
	score += int(passive.get("day_action_mp_add", 0)) * 5
	score += int(passive.get("day_mp_gain_flat", 0)) * 4
	score += int(round(float(passive.get("day_mp_gain_mul", 0.0)) * 20.0))
	score += int(passive.get("battle_start_draw_add", 0)) * 10
	score += int(passive.get("turn_start_draw_add", 0)) * 14
	score += int(passive.get("attack_damage_add", 0)) * 9
	score += int(passive.get("block_card_block_add", 0)) * 7
	score += int(passive.get("skill_play_heal_add", 0)) * 8
	var power_density = 2 if _deck_type_count("power") >= 2 else 1
	score += int(passive.get("first_power_play_block_add", 0)) * 3 * power_density
	score += int(passive.get("first_power_play_draw_add", 0)) * 8 * power_density
	score += int(passive.get("power_play_block_add", 0)) * 3 * power_density
	score += int(passive.get("power_play_enemy_damage", 0)) * 4 * power_density
	score += int(passive.get("power_play_heal_add", 0)) * 5 * power_density
	score += int(passive.get("turn_start_enemy_damage", 0)) * 8
	score += int(passive.get("turn_start_random_enemy_damage", 0)) * 8
	score += int(passive.get("turn_start_random_hand_cost_down", 0)) * 12
	score += int(passive.get("first_hit_damage_reduction", 0)) * 8
	score += int(passive.get("question_ambush_avoid", 0)) * 6
	score += int(passive.get("question_bonus_positive_choices", 0)) * 8
	score += int(round(float(passive.get("rest_heal_ratio_add", 0.0)) * 60.0))
	score += int(passive.get("shop_remove_free", 0)) * 5
	if passive.has("shop_remove_cost_mul"):
		score += int(round((1.0 - float(passive.get("shop_remove_cost_mul", 1.0))) * 10.0))
	score += int(passive.get("shop_remove_extra", 0)) * 5
	score += int(passive.get("turn_start_block_roll_amount", 0) * float(passive.get("turn_start_block_roll_chance", 0.0)) * 3.0)
	score += _status_bundle_score(passive.get("battle_start_enemy_statuses", []))
	for effect in relic.get("on_gain_effects", []):
		match str(effect.get("op", "")):
			"max_hp_add":
				score += int(effect.get("amount", 0)) * 5
			"base_energy_add":
				score += int(effect.get("amount", 0)) * 20
	return score

func _deck_type_count(card_type: String) -> int:
	var count = 0
	for card_variant in state.deck:
		if str(_ensure_dict(card_variant).get("type", "")) == card_type:
			count += 1
	return count

func _status_bundle_score(items: Array) -> int:
	var score = 0
	for item in items:
		score += int(item.get("stacks", 1)) * 6
	return score

func _intent_damage(intent: String) -> int:
	var total = 0
	var japanese_damage = RegEx.new()
	japanese_damage.compile("(\\d+)ダメージ")
	for result in japanese_damage.search_all(intent):
		total += int(result.get_string(1))
	var legacy_damage = RegEx.new()
	legacy_damage.compile("(\\d+)\\s*dmg")
	for result in legacy_damage.search_all(intent):
		total += int(result.get_string(1))
	return total

func _track_battle_phase(final_pass: bool = false) -> void:
	if state.phase == "battle":
		if not in_battle:
			in_battle = true
			battle_count += 1
			current_battle_peak_turn = 1
			current_battle_start_hp = state.hp
			current_battle_min_hp = state.hp
			var kind = str(state.battle.get("kind", "unknown"))
			battle_kinds[kind] = int(battle_kinds.get(kind, 0)) + 1
			var enemy = state.battle.get("enemy", {})
			var encounter_leader = _ensure_dict(state.battle.get("encounter_leader", {}))
			var tracked_enemy = encounter_leader if not encounter_leader.is_empty() else enemy
			var template_id = str(state.battle.get("encounter_template_id", ""))
			var enemies = _ensure_array(state.battle.get("enemies", []))
			current_battle_info = {
				"day": state.day,
				"kind": kind,
				"id": str(tracked_enemy.get("id", str(tracked_enemy.get("name", kind)))),
				"name": str(tracked_enemy.get("name", kind)),
				"max_hp": int(tracked_enemy.get("max_hp", state.battle.get("enemy_max_hp", 0))),
				"template_id": template_id,
				"enemy_count": enemies.size(),
				"group_id": _battle_group_id(enemies, template_id),
				"group_name": _battle_group_name(enemies, str(tracked_enemy.get("name", kind)))
			}
			if kind == "boss" or kind == "final":
				boss_names.append(str(tracked_enemy.get("name", kind)))
		current_battle_peak_turn = max(current_battle_peak_turn, int(state.battle.get("turn", 1)))
		current_battle_min_hp = min(current_battle_min_hp, state.hp)
	else:
		if in_battle or final_pass:
			if in_battle:
				battle_turn_total += current_battle_peak_turn
				battle_turn_max = max(battle_turn_max, current_battle_peak_turn)
				_record_battle_turns()
				_record_battle_template_stats()
				in_battle = false
				current_battle_info = {}

func _track_retire_count() -> void:
	if state.retire_count == last_retire_count:
		return
	if print_run_log:
		print("retire_row\t%d\t%d\t%d\t%s\t%s\t%d\t%d\t%d\t%d" % [
			sim_seed,
			steps,
			state.day,
			state.phase,
			str(_ensure_dict(state.current_event).get("id", "")),
			state.retire_count,
			state.hp,
			state.mp,
			state.st
		])
	last_retire_count = state.retire_count

func _record_battle_turns() -> void:
	var enemy_id = str(current_battle_info.get("group_id", current_battle_info.get("id", "unknown")))
	if enemy_id == "":
		enemy_id = "unknown"
	var item = battle_turns_by_enemy.get(enemy_id, {
		"id": enemy_id,
		"name": str(current_battle_info.get("group_name", current_battle_info.get("name", enemy_id))),
		"kind": str(current_battle_info.get("kind", "unknown")),
		"count": 0,
		"turn_total": 0,
		"turn_max": 0,
		"hp_after_total": 0
	})
	item["count"] = int(item.get("count", 0)) + 1
	item["turn_total"] = int(item.get("turn_total", 0)) + current_battle_peak_turn
	item["turn_max"] = max(int(item.get("turn_max", 0)), current_battle_peak_turn)
	item["hp_after_total"] = int(item.get("hp_after_total", 0)) + state.hp
	battle_turns_by_enemy[enemy_id] = item
	if print_battle_log:
		print("battle_row\t%d\t%s\t%s\t%s\t%d\t%d\t%d\t%s\t%d\t%d\t%d" % [
			sim_seed,
			str(current_battle_info.get("kind", "unknown")),
			enemy_id,
			str(current_battle_info.get("group_name", current_battle_info.get("name", enemy_id))),
			current_battle_peak_turn,
			int(current_battle_info.get("day", 0)),
			state.hp,
			str(current_battle_info.get("template_id", "")),
			int(current_battle_info.get("enemy_count", 1)),
			_battle_damage_taken(),
			1 if _battle_was_loss() else 0
		])

func _record_battle_template_stats() -> void:
	var template_id = str(current_battle_info.get("template_id", ""))
	if template_id == "":
		return
	var item = battle_stats_by_template.get(template_id, {
		"id": template_id,
		"kind": str(current_battle_info.get("kind", "unknown")),
		"name": str(current_battle_info.get("group_name", template_id)),
		"enemy_count": int(current_battle_info.get("enemy_count", 0)),
		"count": 0,
		"turn_total": 0,
		"turn_max": 0,
		"damage_taken_total": 0,
		"losses": 0
	})
	item["count"] = int(item.get("count", 0)) + 1
	item["turn_total"] = int(item.get("turn_total", 0)) + current_battle_peak_turn
	item["turn_max"] = max(int(item.get("turn_max", 0)), current_battle_peak_turn)
	item["damage_taken_total"] = int(item.get("damage_taken_total", 0)) + _battle_damage_taken()
	item["losses"] = int(item.get("losses", 0)) + (1 if _battle_was_loss() else 0)
	battle_stats_by_template[template_id] = item

func _battle_damage_taken() -> int:
	return max(0, current_battle_start_hp - current_battle_min_hp)

func _battle_was_loss() -> bool:
	return current_battle_min_hp <= 0

func _print_summary() -> void:
	var avg_turns = float(battle_turn_total) / max(1, battle_count)
	print("Simulation finished")
	print("seed %d" % sim_seed)
	print("ai_profile %s" % ai_profile)
	print("slot %d" % sim_slot)
	print("run_mode %s" % state.run_mode)
	print("runtime_seconds %.3f" % (float(Time.get_ticks_msec() - started_at_msec) / 1000.0))
	print("ending %s %s" % [state.ending_id, state.ending_title])
	print("steps %d" % steps)
	print("phase_steps %s" % JSON.stringify(phase_steps))
	print("reload_ok %s" % str(did_reload))
	print("battles %d" % battle_count)
	print("battle_turn_total %d" % battle_turn_total)
	print("avg_battle_turns %s" % str(avg_turns))
	print("max_battle_turns %d" % battle_turn_max)
	print("battle_kinds %s" % JSON.stringify(battle_kinds))
	print("bosses %s" % JSON.stringify(boss_names))
	print("battle_turns_by_enemy %s" % JSON.stringify(_battle_turn_summary()))
	print("battle_templates %s" % JSON.stringify(_battle_template_summary()))
	print("final_route %s" % str(state.final_route_id))
	print("final_mp %d" % state.mp)
	print("deck_size %d" % state.deck.size())
	print("relic_count %d" % state.relics.size())
	print("day %d loop %d phase %s hp %d mp %d touch %d distortion %d st %d backflow_count %d retire_count %d energy %d relic_count %d relic_ids %s" % [state.day, state.loop_index, state.phase, state.hp, state.mp, state.touch_count, state.distortion, state.st, state.backflow_total_count, state.retire_count, state.energy, state.relics.size(), ",".join(state.relics)])
	print("deck_ids %s" % ",".join(_final_deck_ids()))
	var deck_profile = _final_deck_profile()
	print("deck_profile attack %d skill %d power %d memory %d curse %d damage %d block %d" % [deck_profile.attack, deck_profile.skill, deck_profile.power, deck_profile.memory, deck_profile.curse, deck_profile.damage, deck_profile.block])
	print("card_telemetry %s" % JSON.stringify(_card_telemetry_payload()))
	print("relic_telemetry %s" % JSON.stringify({"owned":state.relics,"trigger_count":relic_trigger_count,"effect_total":relic_effect_total}))
	if print_run_log:
		for entry in state.log:
			print("run_log\t%s" % str(entry))

func _final_deck_ids() -> Array:
	var ids = []
	for card_variant in state.deck:
		var card = _ensure_dict(card_variant)
		ids.append(str(card.get("base_id", card.get("id", ""))))
	return ids

func _track_card_reward(chosen_index: int) -> void:
	for card_variant in state.pending_card_choices:
		var card = _ensure_dict(card_variant)
		var card_id = str(card.get("base_id", card.get("id", "")))
		card_presented[card_id] = int(card_presented.get(card_id, 0)) + 1
	if chosen_index >= 0 and chosen_index < state.pending_card_choices.size():
		var chosen = _ensure_dict(state.pending_card_choices[chosen_index])
		var chosen_id = str(chosen.get("base_id", chosen.get("id", "")))
		card_picked[chosen_id] = int(card_picked.get(chosen_id, 0)) + 1

func _track_card_play(index: int) -> void:
	var hand = _ensure_array(state.battle.get("hand", []))
	if index < 0 or index >= hand.size():
		return
	var card = _ensure_dict(hand[index])
	var card_id = str(card.get("base_id", card.get("id", "")))
	card_played[card_id] = int(card_played.get(card_id, 0)) + 1
	if str(card.get("type", "")) == "power":
		_track_power_relic_triggers()
		power_activation_count[card_id] = int(power_activation_count.get(card_id, 0)) + 1
		power_activation_turn_total[card_id] = int(power_activation_turn_total.get(card_id, 0)) + int(state.battle.get("turn", 1))

func _track_power_relic_triggers() -> void:
	var first = not bool(state.battle.get("relic_power_played", false))
	for relic_id_variant in state.relics:
		var relic_id = str(relic_id_variant)
		var passive = _ensure_dict(director.data.get_relic(relic_id).get("passive", {}))
		var amount = int(passive.get("power_play_block_add", 0)) + int(passive.get("power_play_enemy_damage", 0)) + int(passive.get("power_play_heal_add", 0))
		if first:
			amount += int(passive.get("first_power_play_block_add", 0)) + int(passive.get("first_power_play_draw_add", 0))
		if amount > 0:
			relic_trigger_count[relic_id] = int(relic_trigger_count.get(relic_id, 0)) + 1
			relic_effect_total[relic_id] = int(relic_effect_total.get(relic_id, 0)) + amount

func _card_telemetry_payload() -> Dictionary:
	var upgraded = {}
	for card_variant in state.deck:
		var card = _ensure_dict(card_variant)
		if bool(card.get("upgraded", false)):
			var card_id = str(card.get("base_id", card.get("id", "")))
			upgraded[card_id] = int(upgraded.get(card_id, 0)) + 1
	return {"presented":card_presented,"picked":card_picked,"played":card_played,"upgraded":upgraded,"power_activation_count":power_activation_count,"power_activation_turn_total":power_activation_turn_total}

func _final_deck_profile() -> Dictionary:
	var result = {"attack": 0, "skill": 0, "power": 0, "memory": 0, "curse": 0, "damage": 0, "block": 0}
	for card_variant in state.deck:
		var card = _ensure_dict(card_variant)
		var card_type = str(card.get("type", ""))
		if card_type == "attack": result.attack += 1
		if card_type == "skill": result.skill += 1
		if card_type == "power": result.power += 1
		if card_type == "curse" or str(card.get("rarity", "")) == "curse": result.curse += 1
		if str(card.get("rarity", "")) == "memory": result.memory += 1
		for effect_variant in _ensure_array(card.get("effects", [])):
			var effect = _ensure_dict(effect_variant)
			if str(effect.get("op", "")) == "hp_damage":
				result.damage += int(effect.get("amount", 0)) * int(effect.get("times", 1))
			elif str(effect.get("op", "")) == "block_add":
				result.block += int(effect.get("amount", 0))
	return result

func _print_final_choice_row() -> void:
	var plan = director._resolve_final_route_plan()
	if state.final_route_locked in ["true", "fiction"]:
		var locked_rule = _ensure_dict(_ensure_dict(director.data.ending_rules.get("routes", {})).get(state.final_route_locked, {}))
		plan = {
			"route_id": state.final_route_locked,
			"boss_id": str(locked_rule.get("boss_id", "")),
			"label": str(locked_rule.get("label", state.final_route_locked))
		}
	print("final_choice_row\t%d\t%d\t%d\t%s\t%s\t%s\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%s\t%d" % [
		sim_seed,
		state.day,
		state.loop_index,
		str(plan.get("route_id", "")),
		str(plan.get("boss_id", "")),
		str(plan.get("label", "")),
		state.hp,
		state.max_hp,
		state.mp,
		state.st,
		state.touch_count,
		state.distortion,
		state.deck.size(),
		state.relics.size(),
		state.retire_count,
		state.energy,
		",".join(state.relics),
		state.backflow_total_count
	])

func _print_battle_trace(label: String, choice: Dictionary = {}) -> void:
	if not print_battle_trace or state.phase != "battle":
		return
	var battle = state.battle
	var choice_label = ""
	if not choice.is_empty():
		if str(choice.get("cmd", "")) == "card":
			var hand = _ensure_array(battle.get("hand", []))
			var index = int(choice.get("index", -1))
			if index >= 0 and index < hand.size():
				var card = _ensure_dict(hand[index])
				choice_label = "%s:%s" % [str(choice.get("cmd", "")), str(card.get("id", card.get("name", index)))]
		else:
			choice_label = str(choice.get("cmd", ""))
	print("battle_trace\t%s\t%d\t%s\t%s\t%d\t%d\t%d\t%d\t%d\t%d\t%s\t%s\t%s\t%s\t%s" % [
		label,
		sim_seed,
		route_target,
		str(_ensure_dict(battle.get("enemy", {})).get("id", "")),
		int(battle.get("turn", 0)),
		state.hp,
		int(battle.get("player_block", 0)),
		int(battle.get("energy", 0)),
		int(battle.get("enemy_hp", 0)),
		int(battle.get("enemy_block", 0)),
		str(battle.get("next_intent", "")),
		_status_summary(_ensure_dict(battle.get("player_statuses", {}))),
		_status_summary(_ensure_dict(battle.get("enemy_statuses", {}))),
		_hand_summary(_ensure_array(battle.get("hand", []))),
		choice_label
	])

func _status_summary(statuses: Dictionary) -> String:
	if statuses.is_empty():
		return "-"
	var parts = []
	for key in statuses.keys():
		parts.append("%s:%d" % [str(key), int(statuses[key])])
	parts.sort()
	return ",".join(parts)

func _hand_summary(hand: Array) -> String:
	var parts = []
	for card_variant in hand:
		var card = _ensure_dict(card_variant)
		parts.append("%s:%d" % [str(card.get("id", card.get("name", "card"))), int(card.get("cost", 0))])
	return ",".join(parts)

func _battle_turn_summary() -> Array:
	var result = []
	var keys = battle_turns_by_enemy.keys()
	keys.sort()
	for key_variant in keys:
		var item = battle_turns_by_enemy[key_variant]
		var count = int(item.get("count", 0))
		result.append({
			"id": str(item.get("id", key_variant)),
			"name": str(item.get("name", key_variant)),
			"kind": str(item.get("kind", "unknown")),
			"count": count,
			"avg_turns": float(item.get("turn_total", 0)) / max(1, count),
			"max_turns": int(item.get("turn_max", 0)),
			"avg_hp_after": float(item.get("hp_after_total", 0)) / max(1, count)
		})
	return result

func _battle_template_summary() -> Array:
	var result = []
	var keys = battle_stats_by_template.keys()
	keys.sort()
	for key_variant in keys:
		var item = battle_stats_by_template[key_variant]
		var count = int(item.get("count", 0))
		result.append({
			"id": str(item.get("id", key_variant)),
			"name": str(item.get("name", key_variant)),
			"kind": str(item.get("kind", "unknown")),
			"enemy_count": int(item.get("enemy_count", 0)),
			"count": count,
			"avg_turns": float(item.get("turn_total", 0)) / max(1, count),
			"max_turns": int(item.get("turn_max", 0)),
			"avg_damage_taken": float(item.get("damage_taken_total", 0)) / max(1, count),
			"losses": int(item.get("losses", 0)),
			"loss_rate": float(item.get("losses", 0)) / max(1, count)
		})
	return result

func _battle_group_id(enemies: Array, template_id: String) -> String:
	if template_id != "":
		return template_id
	if enemies.is_empty():
		return str(current_battle_info.get("id", "unknown"))
	var ids = []
	for enemy_state_variant in enemies:
		var enemy_state = _ensure_dict(enemy_state_variant)
		var enemy = _ensure_dict(enemy_state.get("data", {}))
		ids.append(str(enemy.get("id", enemy.get("name", "enemy"))))
	return "+".join(ids)

func _battle_group_name(enemies: Array, fallback: String) -> String:
	if enemies.is_empty():
		return fallback
	var names = []
	for enemy_state_variant in enemies:
		var enemy_state = _ensure_dict(enemy_state_variant)
		var enemy = _ensure_dict(enemy_state.get("data", {}))
		names.append(str(enemy.get("name", "敵")))
	return " / ".join(names)

func _pressure_to_st(amount: int) -> int:
	return amount * max(1, int(director.data.backflow_events.get("pressure_to_st_multiplier", 6)))

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []
