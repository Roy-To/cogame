extends SceneTree

func _init() -> void:
	var failures = []
	var director_source = FileAccess.get_file_as_string("res://scripts/core/run_director.gd")
	var engine_source = FileAccess.get_file_as_string("res://scripts/core/battle_engine.gd")
	for contract in [
		"battle_engine.play_card(self, index)",
		"battle_engine.end_turn(self)",
		"battle_engine.execute_enemy_turn(self)"
	]:
		if director_source.find(contract) < 0:
			failures.append("director wrapper missing: %s" % contract)
	for implementation_marker in [
		"hand.remove_at(index)",
		"execute_enemy_turn(host)",
		"for index_variant in host._living_enemy_indices()"
	]:
		if engine_source.find(implementation_marker) < 0:
			failures.append("battle engine implementation missing: %s" % implementation_marker)
	if director_source.find("hand.remove_at(index)") >= 0:
		failures.append("card execution leaked back into director")
	_check_card_availability(failures)
	_check_retained_target(failures)
	_check_pursuit_source(failures)
	_check_lock_source(failures)
	_check_relic_victory(failures)
	if failures.is_empty():
		print("Battle engine boundary checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)

func _check_card_availability(failures: Array) -> void:
	var scene = preload("res://scripts/main.gd").new()
	var state = preload("res://scripts/core/run_state.gd").new()
	var director = preload("res://scripts/core/run_director.gd").new()
	scene.state = state
	scene.director = director
	director.setup(state, 1, false)
	director.rng.seed = 420
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 3
	director.debug_start_encounter_template("common_full_future_five")
	director.select_enemy_target(3)
	var hand = []
	for id in ["def_defend", "atk_scratch_all", "atk_strike", "atk_strike", "curse_grit", "def_defend", "pwr_waking", "atk_strike"]:
		hand.append(director.data.get_card(id))
	hand[3]["can_target_back_row"] = true
	hand[5]["locked"] = true
	hand[7]["cost"] = 4
	state.battle["energy"] = 3
	state.battle["hand"] = hand
	state.battle["active_powers"] = [hand[6].duplicate(true)]
	var blocked = "前列が道を塞いでいる。後列へ届くカードが必要。"
	var reasons = ["", "", blocked, "", "使用不可", "使用不可: LOCK", "『覚醒』は既に発動している。", "Energy不足 3/4"]
	var expected_commands = []
	var before = state.battle.duplicate(true)
	var rng_before = director.rng.state
	for i in range(hand.size()):
		var reason = scene._battle_card_unavailable_reason(hand[i])
		if reason != reasons[i]:
			failures.append("card %d expected '%s', got '%s'" % [i, reasons[i], reason])
		if reasons[i] == "":
			expected_commands.append({"cmd": "battle_card", "arg": i})
	expected_commands.append({"cmd": "battle_end_turn"})
	if scene.phase_command_bus.legal_commands(director, state) != expected_commands:
		failures.append("battle commands must contain only playable cards and end turn")
	if scene._battle_card_unavailable_reason(hand[2], false) != "" or scene._battle_card_unavailable_reason(hand[7], false) != reasons[7]:
		failures.append("mobile preview should defer only target validation")
	if state.battle != before or director.rng.state != rng_before:
		failures.append("card availability must not change combat state or RNG")
	state.battle["selected_enemy_index"] = -1
	scene.phase_command_bus.legal_commands(director, state)
	scene._battle_card_unavailable_reason(hand[2])
	if state.battle.get("selected_enemy_index") != -1:
		failures.append("a preview must not replace a stale target selection")
	state.battle["selected_enemy_index"] = 3
	director.play_battle_card(7)
	if state.last_message != blocked or state.battle != before:
		failures.append("execution must reject the target before charging energy")
	director.play_battle_card(0)
	if state.battle.get("player_block") != 5 or state.battle.get("energy") != 2:
		failures.append("guard should be playable with a protected enemy selected")
	scene.free()

func _encounter(id: String):
	var director = preload("res://scripts/core/run_director.gd").new()
	director.setup(preload("res://scripts/core/run_state.gd").new(), 98, false)
	director.rng.seed = 420
	director.state.reset(director.data.run_config, director.data.starting_deck(), 2, {}, false, "hard")
	director.state.day = 6
	director.debug_start_encounter_template(id)
	return director

func _check_retained_target(failures: Array) -> void:
	# Warps visit the back row last. Only the player's aim returns to the
	# primary enemy after all start-of-battle effects have been resolved.
	var warped = _encounter("common_front_back")
	warped.state.relics = ["elite_eternal_hourglass"]
	warped.backflow_service.queue_pending_enemy_warp({"block": 8, "fury": 1})
	warped.debug_start_encounter_template("common_front_back")
	if warped.state.battle.selected_enemy_index != 0 or not warped.enemy_target_blocked_reason(warped._current_enemy_index()).is_empty():
		failures.append("applying a warp left the initial target behind the front row")
	for index in range(2):
		var enemy = warped.state.battle.enemies[index]
		if enemy.block != (8 if index == 0 else 5) or int(enemy.statuses.get("fury", 0)) < 1:
			failures.append("restoring the initial target changed a warp or the opening relic hit")
	for index in [1, 3]:
		var director = _encounter("common_full_future_five")
		var battle = director.state.battle
		director.select_enemy_target(index)
		director.end_battle_turn()
		if battle.selected_enemy_index != index or battle.enemy_hp != battle.enemies[index].hp or battle.enemy_block != battle.enemies[index].block:
			failures.append("enemy actions replaced target %d or its displayed stats" % index)
		var blocked = director.battle_card_unavailable_reason(director.data.get_card("atk_strike"))
		if (index == 1) != blocked.is_empty():
			failures.append("target restoration changed front-row protection")
		for id in ["atk_scratch_all", "atk_row_echo"]:
			director.select_enemy_target(index)
			battle.hand = [director.data.get_card(id)]
			battle.energy = 3
			director.play_battle_card(0)
			if not battle.hand.is_empty() or battle.selected_enemy_index != index:
				failures.append("%s changed selected target %d" % [id, index])
	var taunt = _encounter("elite_cart_support")
	taunt.select_enemy_target(1)
	taunt.end_battle_turn()
	if taunt.state.battle.selected_enemy_index != 1 or not taunt.battle_card_unavailable_reason(taunt.data.get_card("atk_strike")).contains("挑発"):
		failures.append("restoring an explicit target must not bypass taunt")
	var hourglass = _encounter("common_front_pair")
	var pair = []
	for side in ["left", "right"]:
		pair.append(hourglass._make_enemy_state({"name": side, "pattern": []}, 20, 0, "front", side))
	hourglass._start_battle_with_enemies("common", pair)
	hourglass.state.relics = ["elite_eternal_hourglass"]
	hourglass.select_enemy_target(0)
	hourglass.end_battle_turn()
	var after = hourglass.state.battle
	if after.selected_enemy_index != 0 or after.enemies[0].hp != 20 or after.enemies[1].hp != 17:
		failures.append("restoration must occur after the original start-of-turn relic hit")
	var automatic = _encounter("common_full_future_five")
	automatic.select_enemy_target(1)
	automatic.state.battle.hand = [{"end_turn_effects": [{"op": "hp_damage", "target": "all_enemies", "amount": 1}]}]
	automatic.end_battle_turn()
	if automatic.state.battle.selected_enemy_index != 1:
		failures.append("end-of-turn hand effects replaced the player's target")
	var defeated = _encounter("common_front_pair")
	defeated.select_enemy_target(0)
	var battle = defeated.state.battle
	battle.hand = [{"name": "Test", "cost": 0, "effects": [{"op": "hp_damage", "target": "target", "amount": 999}]}]
	defeated.play_battle_card(0)
	if battle.selected_enemy_index != 1 or battle.enemies[0].alive:
		failures.append("a defeated target must not be restored")
	# Enemy array order is not a guarantee of reachability after a defeat.
	var group = []
	for row in ["front", "back", "front"]:
		group.append(defeated._make_enemy_state({"name": row, "pattern": []}, 20, group.size(), row, "center"))
	defeated._start_battle_with_enemies("common", group)
	battle = defeated.state.battle
	battle.hand = [defeated.data.get_card("atk_strike")]
	battle.enemies[0].hp = 1
	defeated._sync_enemy_mirror_from_current()
	defeated.play_battle_card(0)
	if battle.selected_enemy_index != 2 or battle.enemies[0].alive or battle.enemy_hp != battle.enemies[2].hp:
		failures.append("a defeated target should give way to a reachable enemy")

func _check_pursuit_source(failures: Array) -> void:
	var director = _encounter("boss_day6_keyring_formation")
	var battle = director.state.battle
	director.select_enemy_target(0)
	battle.played_this_turn = 3
	director._handle_player_end_turn_specials()
	if battle.enemies[2].statuses.has("pursuit"):
		failures.append("pursuit triggered before the fourth card")
	battle.hand = [director.data.get_card("atk_scratch_all")]
	director.play_battle_card(0)
	director._handle_player_end_turn_specials()
	if battle.selected_enemy_index != 0 or battle.enemies[2].statuses.get("pursuit") != 1 or battle.enemies[0].statuses.has("pursuit"):
		failures.append("pursuit must belong to the watcher regardless of the player's target")

func _check_lock_source(failures: Array) -> void:
	var director = _encounter("boss_day6_keyring_formation")
	# The keyring acts last once the rear guard has been defeated.
	director._apply_battle_effect({"op": "hp_damage", "amount": 999, "target": "back_enemy"}, "player", "enemy")
	director.select_enemy_target(0)
	director.state.battle.turn = 2
	var preview = preload("res://scripts/core/turn_forecast.gd").predict(director)
	director.end_battle_turn()
	var battle = director.state.battle
	var locked = func(card): return card.get("locked", false)
	if battle.selected_enemy_index != 0 or not str(preview.enemy_actions[1].text).contains("封鎖") or battle.hand.filter(locked).size() != 1:
		failures.append("target restoration changed the keyring lock or its forecast")
	director.select_enemy_target(0)
	var saved = director.state.to_dict()
	for legacy in [false, true]:
		if legacy:
			saved.battle.erase("lock_rule")
		director.state.from_dict(saved)
		director.battle_effects.change_block("player", 9)
		if director.state.battle.hand.filter(locked).size() != 1:
			failures.append("the lock released before reaching ten block")
		director.battle_effects.change_block("player", 1)
		if not director.state.battle.hand.filter(locked).is_empty() or director.state.battle.selected_enemy_index != 0:
			failures.append("lock release failed after retargeting and resuming (legacy=%s)" % legacy)

func _check_relic_victory(failures: Array) -> void:
	for trigger in ["power", "turn_start"]:
		var state = preload("res://scripts/core/run_state.gd").new()
		var director = preload("res://scripts/core/run_director.gd").new()
		director.setup(state, 98, false)
		director.rng.seed = 420
		state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
		var enemy = director._make_enemy_state({"name": "Fixture", "pattern": []}, 1, 0, "front", "center")
		director._start_battle_with_enemies("common", [enemy])
		state.relics = ["elite_eternal_hourglass"]
		if trigger == "power":
			state.battle["hand"] = [director.data.get_card("pwr_waking")]
			director.play_battle_card(0)
		else:
			director._begin_player_turn()
		if state.phase != "card_reward" or not state.battle.is_empty():
			failures.append("relic victory during %s must leave battle empty: %s %s" % [trigger, state.phase, state.battle.keys()])
