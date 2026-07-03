extends SceneTree

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")
const SaveManager = preload("res://scripts/core/save_manager.gd")

var state
var director
var save_manager = SaveManager.new()

var steps = 0
var did_reload = false
var battle_count = 0
var battle_turn_total = 0
var battle_turn_max = 0
var in_battle = false
var current_battle_peak_turn = 0
var current_battle_info = {}
var battle_turns_by_enemy = {}
var battle_kinds = {}
var boss_names = []
var sim_seed = 1337
var sim_slot = 1
var verify_reload = true
var print_battle_log = false
var battle_only_id = ""
var skip_tutorial = false
var print_final_log = false
var route_target = ""
var print_battle_trace = false

func _init() -> void:
	sim_seed = int(OS.get_environment("COGAME_SIM_SEED")) if OS.has_environment("COGAME_SIM_SEED") else 1337
	sim_slot = int(OS.get_environment("COGAME_SIM_SLOT")) if OS.has_environment("COGAME_SIM_SLOT") else 1
	verify_reload = OS.get_environment("COGAME_SIM_VERIFY_RELOAD") != "0" if OS.has_environment("COGAME_SIM_VERIFY_RELOAD") else true
	print_battle_log = OS.get_environment("COGAME_SIM_BATTLE_LOG") == "1" if OS.has_environment("COGAME_SIM_BATTLE_LOG") else false
	battle_only_id = OS.get_environment("COGAME_SIM_BATTLE_ONLY_ID") if OS.has_environment("COGAME_SIM_BATTLE_ONLY_ID") else ""
	skip_tutorial = OS.get_environment("COGAME_SIM_SKIP_TUTORIAL") == "1" if OS.has_environment("COGAME_SIM_SKIP_TUTORIAL") else false
	print_final_log = OS.get_environment("COGAME_SIM_FINAL_LOG") == "1" if OS.has_environment("COGAME_SIM_FINAL_LOG") else false
	route_target = OS.get_environment("COGAME_SIM_ROUTE_TARGET").strip_edges().to_lower() if OS.has_environment("COGAME_SIM_ROUTE_TARGET") else ""
	print_battle_trace = OS.get_environment("COGAME_SIM_BATTLE_TRACE") == "1" if OS.has_environment("COGAME_SIM_BATTLE_TRACE") else false
	save_manager.delete_save(sim_slot)
	_boot_fresh(sim_seed)
	_run()

func _boot_fresh(seed: int) -> void:
	state = RunState.new()
	director = RunDirector.new()
	director.setup(state, sim_slot, false)
	director.rng.seed = seed
	director.begin_new_run(not skip_tutorial)
	if battle_only_id != "":
		_start_battle_only()
	director.save_run()

func _run() -> void:
	if battle_only_id != "":
		_run_battle_only()
		return
	while state.phase != "ended" and steps < 5000:
		steps += 1
		_track_battle_phase()
		if verify_reload and not did_reload and (steps > 40 and (state.phase == "battle" or state.day >= 3)):
			_verify_save_reload()
		_match_phase()
		director.save_run()
	_track_battle_phase(true)
	if state.phase != "ended":
		push_error("Simulation did not finish within step budget")
		quit(1)
	_print_summary()
	quit()

func _run_battle_only() -> void:
	while state.phase == "battle" and steps < 2000:
		steps += 1
		_track_battle_phase()
		var choice = _choose_battle_action()
		if choice["cmd"] == "card":
			director.play_battle_card(choice["index"])
		else:
			director.end_battle_turn()
	_track_battle_phase(true)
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
			director.resolve_event_choice(_choose_event_choice())
		"day":
			director.perform_day_action(_choose_day_action())
		"shop":
			director.resolve_shop(_choose_shop_action())
		"night_map":
			var night_index = _choose_night_node()
			if print_final_log and _night_node_kind(night_index) == "final":
				_print_final_choice_row()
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
				director.play_battle_card(choice["index"])
			else:
				_print_battle_trace("end", choice)
				director.end_battle_turn()
		"card_reward":
			director.choose_card_reward(_choose_card_reward())
		"relic_reward":
			director.choose_relic_reward(_choose_relic_reward())
		"card_delete":
			director.choose_card_delete(_choose_delete_choice()) if state.pending_delete_choices.size() > 0 else director.cancel_card_delete()
		"memory_choice":
			director.resolve_memory_choice(_choose_memory_choice())
		"ended":
			return
		_:
			push_error("Unhandled phase: %s" % state.phase)
			quit(1)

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
		push_error("Save reload mismatch")
		quit(1)
	if snapshot["phase"] == "battle" and reloaded_state.battle.is_empty():
		push_error("Battle state was not restored")
		quit(1)
	state = reloaded_state
	director = reloaded_director
	did_reload = true
	print("Reload check: ok at step %d day %d phase %s" % [steps, state.day, state.phase])

func _choose_day_action() -> String:
	if route_target == "true" and not bool(state.flags.get("run_book_key_complete", false)) and not _tutorial_day_action_locked("book") and not state.day_actions_used.has("book"):
		return "book"
	if route_target == "fiction" and not bool(state.flags.get("run_book_mirror_complete", false)) and not _tutorial_day_action_locked("book") and not state.day_actions_used.has("book"):
		return "book"
	var options = ["book", "chores", "walk", "nap", "shop"]
	for action in options:
		if not state.day_actions_used.has(action):
			if _tutorial_day_action_locked(action):
				continue
			if action == "shop" and state.mp < 2:
				continue
			return action
	return "walk"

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
	var best_relic_index = -1
	var best_relic_score = -100000
	for i in range(state.shop_relic_offers.size()):
		var relic = state.shop_relic_offers[i]
		if relic.is_empty():
			continue
		var cost = director.shop_relic_cost(relic)
		if cost > state.mp:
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
		if curses > 0 and director.shop_remove_cost() <= state.mp:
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
	return score

func _choose_rest_action() -> String:
	var removable_curses = 0
	for card in state.deck:
		if str(card.get("rarity", "")) == "curse" or str(card.get("type", "")) == "curse":
			removable_curses += 1
	if removable_curses > 0:
		return "delete"
	if float(state.hp) / float(max(1, state.max_hp)) < 0.55:
		return "heal"
	return "card"

func _choose_event_choice() -> int:
	var choices = state.current_event.get("choices", [])
	var best_index = 0
	var best_score = -100000
	for i in range(choices.size()):
		var score = _score_effects(choices[i].get("effects", []))
		if score > best_score:
			best_score = score
			best_index = i
	return best_index

func _score_effects(effects: Array) -> int:
	var score = 0
	for effect in effects:
		match str(effect.get("op", "")):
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

func _score_route_flag(flag_id: String) -> int:
	if route_target == "true":
		if flag_id == "book_key":
			return 1000
		if flag_id == "book_mirror":
			return -100
	if route_target == "fiction":
		if flag_id == "book_mirror":
			return 1000
		if flag_id == "book_key":
			return -20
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
	if route_target == "fiction":
		return "write"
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
	var intent = str(state.battle.get("next_intent", ""))
	var need_block = _intent_damage(intent) > int(state.battle.get("player_block", 0))
	var hp_ratio = float(state.hp) / float(max(1, state.max_hp))
	var best_index = -1
	var best_score = -100000
	for i in range(hand.size()):
		var card = hand[i]
		if bool(card.get("locked", false)):
			continue
		var cost = int(card.get("cost", -1))
		if cost < 0 or cost > energy:
			continue
		var score = _battle_card_score(card, need_block)
		if score > best_score:
			best_score = score
			best_index = i
	if best_index >= 0:
		return {"cmd": "card", "index": best_index}
	return {"cmd": "end"}

func _battle_card_score(card: Dictionary, need_block: bool) -> int:
	var score = 0
	for effect in card.get("effects", []):
		match str(effect.get("op", "")):
			"hp_damage":
				var amount = int(effect.get("amount", 0)) * int(effect.get("times", 1))
				score += amount * (3 if not need_block else (1 if route_target == "true" else 2))
			"block_add":
				var amount = int(effect.get("amount", 0))
				score += amount * (6 if route_target == "true" and need_block else (4 if need_block else 2))
			"draw":
				score += int(effect.get("amount", 0)) * 5
			"energy_add":
				score += int(effect.get("amount", 0)) * 6
			"status_add":
				score += 7
			"card_add":
				score += 4
			"buff_add":
				score += 5
	score += 4 if str(card.get("rarity", "")) == "memory" else 0
	score -= max(int(card.get("cost", 0)), 0)
	return score

func _score_card(card: Dictionary) -> int:
	var score = 0
	score += {"common": 0, "uncommon": 4, "rare": 8, "memory": 10}.get(str(card.get("rarity", "common")), 0)
	for effect in card.get("effects", []):
		match str(effect.get("op", "")):
			"hp_damage":
				score += int(effect.get("amount", 0)) * int(effect.get("times", 1))
			"block_add":
				score += int(effect.get("amount", 0))
			"draw":
				score += int(effect.get("amount", 0)) * 4
			"status_add":
				score += 5
			"energy_add":
				score += 6
			"card_add":
				score += 4
			"buff_add":
				score += 5
	score -= max(int(card.get("cost", 0)), 0)
	return score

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
	score += int(passive.get("turn_start_enemy_damage", 0)) * 8
	score += int(passive.get("turn_start_random_enemy_damage", 0)) * 8
	score += int(passive.get("turn_start_random_hand_cost_down", 0)) * 12
	score += int(passive.get("first_hit_damage_reduction", 0)) * 8
	score += int(passive.get("question_no_enemy", 0)) * 6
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

func _status_bundle_score(items: Array) -> int:
	var score = 0
	for item in items:
		score += int(item.get("stacks", 1)) * 6
	return score

func _intent_damage(intent: String) -> int:
	var total = 0
	for part in intent.split(","):
		if "dmg" in part:
			var num = part.strip_edges().split(" ")[0]
			if num.is_valid_int():
				total += int(num)
	return total

func _track_battle_phase(final_pass: bool = false) -> void:
	if state.phase == "battle":
		if not in_battle:
			in_battle = true
			battle_count += 1
			current_battle_peak_turn = 1
			var kind = str(state.battle.get("kind", "unknown"))
			battle_kinds[kind] = int(battle_kinds.get(kind, 0)) + 1
			var enemy = state.battle.get("enemy", {})
			current_battle_info = {
				"day": state.day,
				"kind": kind,
				"id": str(enemy.get("id", str(enemy.get("name", kind)))),
				"name": str(enemy.get("name", kind)),
				"max_hp": int(state.battle.get("enemy_max_hp", enemy.get("max_hp", 0)))
			}
			if kind == "boss" or kind == "final":
				boss_names.append(str(enemy.get("name", kind)))
		current_battle_peak_turn = max(current_battle_peak_turn, int(state.battle.get("turn", 1)))
	else:
		if in_battle or final_pass:
			if in_battle:
				battle_turn_total += current_battle_peak_turn
				battle_turn_max = max(battle_turn_max, current_battle_peak_turn)
				_record_battle_turns()
				in_battle = false
				current_battle_info = {}

func _record_battle_turns() -> void:
	var enemy_id = str(current_battle_info.get("id", "unknown"))
	if enemy_id == "":
		enemy_id = "unknown"
	var item = battle_turns_by_enemy.get(enemy_id, {
		"id": enemy_id,
		"name": str(current_battle_info.get("name", enemy_id)),
		"kind": str(current_battle_info.get("kind", "unknown")),
		"count": 0,
		"turn_total": 0,
		"turn_max": 0
	})
	item["count"] = int(item.get("count", 0)) + 1
	item["turn_total"] = int(item.get("turn_total", 0)) + current_battle_peak_turn
	item["turn_max"] = max(int(item.get("turn_max", 0)), current_battle_peak_turn)
	battle_turns_by_enemy[enemy_id] = item
	if print_battle_log:
		print("battle_row\t%d\t%s\t%s\t%s\t%d\t%d\t%d" % [
			sim_seed,
			str(current_battle_info.get("kind", "unknown")),
			enemy_id,
			str(current_battle_info.get("name", enemy_id)),
			current_battle_peak_turn,
			int(current_battle_info.get("day", 0)),
			state.hp
		])

func _print_summary() -> void:
	var avg_turns = float(battle_turn_total) / max(1, battle_count)
	print("Simulation finished")
	print("seed %d" % sim_seed)
	print("slot %d" % sim_slot)
	print("ending %s %s" % [state.ending_id, state.ending_title])
	print("steps %d" % steps)
	print("reload_ok %s" % str(did_reload))
	print("battles %d" % battle_count)
	print("avg_battle_turns %s" % str(avg_turns))
	print("max_battle_turns %d" % battle_turn_max)
	print("battle_kinds %s" % JSON.stringify(battle_kinds))
	print("bosses %s" % JSON.stringify(boss_names))
	print("battle_turns_by_enemy %s" % JSON.stringify(_battle_turn_summary()))
	print("final_route %s" % str(state.final_route_id))
	print("day %d loop %d hp %d mp %d touch %d distortion %d st %d retire_count %d" % [state.day, state.loop_index, state.hp, state.mp, state.touch_count, state.distortion, state.st, state.retire_count])

func _print_final_choice_row() -> void:
	var plan = director._resolve_final_route_plan()
	print("final_choice_row\t%d\t%d\t%d\t%s\t%s\t%s\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d" % [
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
		state.retire_count
	])

func _print_battle_trace(label: String, choice: Dictionary = {}) -> void:
	if not print_battle_trace or state.phase != "battle":
		return
	var battle = state.battle
	if str(battle.get("kind", "")) != "final":
		return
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
			"max_turns": int(item.get("turn_max", 0))
		})
	return result

func _pressure_to_st(amount: int) -> int:
	return amount * max(1, int(director.data.backflow_events.get("pressure_to_st_multiplier", 6)))

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []
