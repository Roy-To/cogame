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
