extends SceneTree

const TestSaveSlot = preload("res://scripts/dev/test_save_slot.gd")

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")
const SaveManager = preload("res://scripts/core/save_manager.gd")

var failures = []

func _init() -> void:
	if not TestSaveSlot.valid_override("COGAME_SPEC_SLOT_BASE", 1, 8):
		quit(1)
		return
	_test_fixed_day_and_night_events()
	_test_night_event_card_upgrade_selection()
	_test_dream_diary_card_upgrade_selection()
	_test_day_action_can_be_cancelled_from_event()
	_test_loop2_rest_reports_its_result()
	_test_night_branching_and_day_heal()
	_test_card_roster_distribution()
	_test_enemy_roster_distribution()
	_test_reward_pool_and_encounter_gates()
	_test_card_reward_choice_count()
	_test_common_encounter_day_bands()
	_test_day2_elite_encounter_pool()
	_test_reading_progress()
	_test_memory_choice_effects()
	_test_backflow_energy_and_reservation()
	_test_final_route_thresholds()
	_test_save_migration_shape()
	_test_save_version_matrix()
	_test_save_manager_repeated_writes()
	_test_save_manager_dev_slots_are_isolated()
	_test_save_manager_recovers_corrupt_primary()
	_test_rng_state_survives_continue()
	_test_forced_event_queue_survives_reload()
	_test_pending_run_effects_survive_reload()
	_test_all_phase_payloads_roundtrip()
	_test_active_playtime_roundtrip()
	_test_run_mode_roundtrip_and_routes()
	_test_run_mode_balance_modifiers()
	_test_tutorial_day1_guided_route()
	_test_tutorial_skip_start()
	_test_tutorial_replay_preserves_loop_progress()
	_test_new_game_keeps_tutorial_completion()
	_test_ending_profile_persistence()
	_test_seen_event_profile_persistence()
	_test_relic_pools_do_not_include_legacy_boss()
	_test_shared_relic_distribution_and_treasure_nodes()
	_test_boss_relic_reward_adds_energy()
	_test_boss_and_final_encounter_formations()
	_test_question_relic_effects()
	_test_normal_final_mirror_special()
	_test_multi_enemy_save_restore_and_resolution()
	_test_multi_enemy_target_rules()
	_test_enemy_pattern_advances_after_turn()
	_test_enemy_special_behaviors()
	_test_relic_combat_passives()
	_test_power_card_lifecycle_and_save()
	_test_power_enemy_and_relic_reactions()
	_test_reward_and_final_phase_transitions()
	_test_sedate_is_consumed_next_turn()
	_test_offense_and_defense_buffs()
	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		quit(1)
		return
	print("Spec regression checks: ok")
	quit()

func _test_fixed_day_and_night_events() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	var loop2_day_event = director.data.fixed_event_for_day_slot(1, "day", 2, {})
	var hospital_reveal_terms = ["病院", "病室", "病棟", "看護師", "医師", "診察", "退院", "消毒液", "点滴"]
	for day in range(1, 8):
		var loop1_day_event = director.data.fixed_event_for_day_slot(day, "day", 1, {})
		_expect(not loop1_day_event.is_empty(), "loop1 has a day intro for Day%d" % day)
		_expect(not _text_has_any(str(loop1_day_event.get("title", "")) + "\n" + str(loop1_day_event.get("text", "")), hospital_reveal_terms), "loop1 Day%d intro does not reveal the hospital" % day)
	_expect(str(director.data.fixed_event_for_day_slot(1, "day", 1, {}).get("title", "")) == "いつもの朝", "loop1 day intro starts in ordinary life")
	_expect(_text_has_any(str(loop2_day_event.get("text", "")), ["看護師", "病院", "病室"]), "loop2 day intro retains the hospital setting")
	director.loop_index = 2
	director.begin_new_run()
	_expect(state.phase == "event", "new run opens first fixed event")
	_expect(str(state.current_event.get("id", "")) == "fixed_day1_day_white_ceiling", "day1 day fixed event opens")
	director.resolve_event_choice(0)
	_expect(state.phase == "day", "day starts after all fixed events resolve")
	state.day_actions_left = 0
	director._start_night()
	_expect(state.phase == "event", "night intro fixed event opens")
	_expect(str(state.current_event.get("id", "")) == "fixed_day1_night_alarm", "day1 night fixed event opens")
	director.resolve_event_choice(0)
	_expect(state.phase == "night_map", "night map starts after night fixed event")

func _test_night_event_card_upgrade_selection() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	for night_event_variant in director.data.night_events:
		var night_event = _ensure_dict(night_event_variant)
		for choice_variant in _ensure_array(night_event.get("choices", [])):
			for effect_variant in _ensure_array(_ensure_dict(choice_variant).get("effects", [])):
				var effect = _ensure_dict(effect_variant)
				if str(effect.get("op", "")) == "card_upgrade":
					_expect(str(effect.get("selection", "")) == "choose", "%s card upgrade uses player selection" % str(night_event.get("id", "night_event")))
	var event = director.data.get_event("ev_mirror_front")
	_expect(not event.is_empty(), "mirror-front night event exists")
	state.phase = "event"
	state.current_event = event.duplicate(true)
	state.pending_return_phase = "night_map"
	state.pending_advance_node = false
	var st_before = state.st
	director.resolve_event_choice(0)
	_expect(state.phase == "card_upgrade", "closing the mirror crack opens card upgrade selection")
	_expect(state.st == st_before, "mirror crack opens upgrade selection without an immediate penalty")
	_expect(not state.pending_upgrade_choices.is_empty(), "upgrade selection lists unupgraded deck cards")
	var deck_index = int(state.pending_upgrade_choices[0])
	_expect(not bool(state.deck[deck_index].get("upgraded", false)), "upgrade choice excludes upgraded cards")
	director.choose_card_upgrade(0)
	_expect(bool(state.deck[deck_index].get("upgraded", false)), "chosen deck card is upgraded")
	_expect(state.phase == "night_map", "upgrade selection returns to the night map")

	var ambush_event = director.data.get_event("ev_night_abandoned_station").duplicate(true)
	for effect_variant in _ensure_array(_ensure_dict(_ensure_array(ambush_event.get("choices", []))[0]).get("effects", [])):
		var effect = _ensure_dict(effect_variant)
		if str(effect.get("op", "")) == "event_ambush":
			effect["chance"] = 1.0
	state.phase = "event"
	state.current_event = ambush_event
	state.pending_return_phase = "night_map"
	state.pending_advance_node = false
	director.resolve_event_choice(0)
	_expect(state.phase == "card_upgrade", "station-record night event opens card selection before its ambush")
	var ambush_upgrade_index = int(state.pending_upgrade_choices[0])
	director.choose_card_upgrade(0)
	_expect(bool(state.deck[ambush_upgrade_index].get("upgraded", false)), "station-record night event upgrades the chosen card")
	_expect(state.phase == "battle", "station-record ambush resolves after card selection")

func _test_dream_diary_card_upgrade_selection() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 3, {})
	state.phase = "shop"
	state.mp = 20
	var already_upgraded = director.data.upgrade_card(state.deck[0])
	state.deck[0] = already_upgraded
	var upgrade_cost = int(director.data.run_config.get("shop", {}).get("upgrade_cost_mp", 2))
	var mp_before = state.mp
	director.resolve_shop("upgrade")
	_expect(state.phase == "card_upgrade", "dream diary upgrade opens card selection")
	_expect(state.mp == mp_before - upgrade_cost, "dream diary upgrade charges its MP cost")
	_expect(bool(state.flags.get("shop_upgrade_used_this_visit", false)), "dream diary upgrade is limited to once per visit")
	_expect(not state.pending_upgrade_choices.is_empty(), "dream diary lists unupgraded deck cards")
	_expect(not state.pending_upgrade_choices.has(0), "dream diary excludes already-upgraded cards")
	var deck_index = int(state.pending_upgrade_choices[0])
	director.choose_card_upgrade(0)
	_expect(bool(state.deck[deck_index].get("upgraded", false)), "dream diary upgrades the selected card")
	_expect(state.phase == "shop", "dream diary upgrade selection returns to the shop")

	state.flags["shop_upgrade_used_this_visit"] = false
	state.mp = 20
	mp_before = state.mp
	director.resolve_shop("upgrade")
	_expect(state.phase == "card_upgrade", "dream diary upgrade can open a cancellable selection")
	director.cancel_card_upgrade()
	_expect(state.phase == "shop", "cancelling dream diary upgrade returns to the shop")
	_expect(state.mp == mp_before, "cancelling dream diary upgrade refunds its MP cost")
	_expect(not bool(state.flags.get("shop_upgrade_used_this_visit", false)), "cancelled dream diary upgrade does not consume the visit limit")

	for i in range(state.deck.size()):
		var card = _ensure_dict(state.deck[i])
		if card.get("upgrade") != null and not bool(card.get("upgraded", false)):
			state.deck[i] = director.data.upgrade_card(card)
	state.mp = 20
	mp_before = state.mp
	director.resolve_shop("upgrade")
	_expect(state.phase == "shop", "dream diary stays in the shop when no cards can be upgraded")
	_expect(state.mp == mp_before, "dream diary does not charge MP when no cards can be upgraded")
	_expect(state.pending_upgrade_choices.is_empty(), "empty upgrade selection leaves no stale choices")

func _test_day_action_can_be_cancelled_from_event() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	director.rng.seed = 9123
	var rng_state_before = director.rng.state
	director.perform_day_action("chores")
	_expect(typeof(state.day_action_cancel_snapshot.get("__rng_state", null)) == TYPE_STRING, "day-action rollback RNG state is safe across JSON saves")
	_expect(state.phase == "event" and director.can_cancel_day_action(), "day event exposes cancellation before a choice is resolved")
	_expect(state.day_actions_left == 1 and state.day_actions_used.has("chores"), "opening a day event temporarily consumes the action")
	director.cancel_day_action()
	_expect(state.phase == "day", "cancelling a day event returns to day selection")
	_expect(state.day_actions_left == 2 and not state.day_actions_used.has("chores"), "cancelling restores the day action count and used actions")
	_expect(director.rng.state == rng_state_before, "cancelling restores the event random state")
	_expect(state.day_action_cancel_snapshot.is_empty(), "cancelling clears the rollback snapshot")
	director.perform_day_action("chores")
	director.resolve_event_choice(0)
	_expect(state.day_action_cancel_snapshot.is_empty(), "resolving a day event commits the selected action")

func _test_loop2_rest_reports_its_result() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	var nap_config = director.data.run_config.get("nap", {})
	nap_config["dream_chance"] = -1.0
	var mp_before = state.mp
	director.perform_day_action("nap")
	_expect(state.phase == "day", "loop2 rest without a dream returns to day selection")
	_expect(state.day_actions_left == 1, "loop2 rest consumes one day action")
	_expect(state.mp == mp_before + int(nap_config.get("base_mp_gain", 4)), "loop2 rest grants its configured MP")
	_expect(state.last_message.contains("休息した。") and state.last_message.contains("MP +"), "loop2 rest reports the action result")
	_expect(state.last_message.contains("昼の残り行動は 1。"), "loop2 rest keeps the remaining-action notice")

func _test_night_branching_and_day_heal() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.loop_index = 1
	var expected_night_lengths = [6, 5, 7, 6, 8, 7, 8]
	for day_index in range(expected_night_lengths.size()):
		_expect(director.night_template_tokens(day_index + 1).size() == expected_night_lengths[day_index], "night route length scales by day tier for Day%d" % (day_index + 1))
	state.loop_index = 2
	state.run_mode = "hard"
	var loop2_night_lengths = [7, 6, 8, 7, 9, 8, 9]
	for day_index in range(loop2_night_lengths.size()):
		_expect(director.night_template_tokens(day_index + 1).size() == loop2_night_lengths[day_index], "Loop2 keeps the full main-route length for Day%d" % (day_index + 1))
	state.loop_index = 3
	var loop3_night_lengths = [5, 5, 6, 5, 7, 6, 7]
	for day_index in range(loop3_night_lengths.size()):
		_expect(director.night_template_tokens(day_index + 1).size() == loop3_night_lengths[day_index], "Loop3 compresses repeated route columns for Day%d" % (day_index + 1))
	state.day = 3
	var mp_before_repeat_route = state.mp
	director._open_night_map()
	_expect(state.mp == mp_before_repeat_route + 3, "Loop3 route compression refunds the skipped common battle MP")
	director._open_night_map()
	_expect(state.mp == mp_before_repeat_route + 3, "Loop3 route compression credit is granted once per day")
	state.loop_index = 1
	state.day = 3
	state.phase = "night_map"
	state.night_nodes = [
		{"depth": 0, "visited": false, "cleared": false},
		{"depth": 1, "visited": false, "cleared": false},
		{"depth": 2, "visited": false, "cleared": false},
		{"depth": 3, "visited": false, "cleared": false}
	]
	_expect(director._refresh_unstarted_loaded_night_route(), "unstarted saved night route adopts the new tier length")
	var rebuilt_max_depth = -1
	for rebuilt_node_variant in state.night_nodes:
		rebuilt_max_depth = maxi(rebuilt_max_depth, int(_ensure_dict(rebuilt_node_variant).get("depth", -1)))
	_expect(rebuilt_max_depth + 1 == 7, "rebuilt Day3 saved route includes the terminal treasure column")
	state.day = 3
	director._open_night_map()
	var branching_nodes = 0
	var max_depth = -1
	for node_variant in state.night_nodes:
		var node = _ensure_dict(node_variant)
		max_depth = maxi(max_depth, int(node.get("depth", -1)))
		if _ensure_array(node.get("next", [])).size() >= 2:
			branching_nodes += 1
	_expect(branching_nodes >= 2, "day3 night route keeps multiple branching choices")
	var initial_count = 0
	for node_variant in state.night_nodes:
		var node = _ensure_dict(node_variant)
		var depth = int(node.get("depth", -1))
		if depth == 0:
			initial_count += 1
		_expect(depth == 0 or not _ensure_array(node.get("prev", [])).is_empty(), "every non-start night node has an incoming route")
		_expect(depth == max_depth or not _ensure_array(node.get("next", [])).is_empty(), "every non-terminal night node has an outgoing route")
	_expect(_ensure_array(state.night_frontier).size() == initial_count, "all first-column routes can be chosen freely")
	var terminal_node = _ensure_dict(state.night_nodes.back())
	_expect(str(terminal_node.get("kind", "")) == "treasure", "day3 terminal node is the shared treasure")
	var prior_column_count = 0
	for node_variant in state.night_nodes:
		if int(_ensure_dict(node_variant).get("depth", -1)) == max_depth - 1:
			prior_column_count += 1
	_expect(_ensure_array(terminal_node.get("prev", [])).size() == prior_column_count, "every route converges on the terminal treasure")
	for depth in range(max_depth - 1):
		var from_nodes = []
		var to_nodes = []
		for node_variant in state.night_nodes:
			var node = _ensure_dict(node_variant)
			if int(node.get("depth", -1)) == depth:
				from_nodes.append(node)
			elif int(node.get("depth", -1)) == depth + 1:
				to_nodes.append(node)
		if from_nodes.size() <= 1 or to_nodes.size() <= 1:
			continue
		var edge_count = 0
		for node_variant in from_nodes:
			edge_count += _ensure_array(_ensure_dict(node_variant).get("next", [])).size()
		_expect(edge_count < from_nodes.size() * to_nodes.size(), "adjacent multi-lane columns keep at least one route disconnected")
	state.day = 2
	director._open_night_map()
	var boss_node = _ensure_dict(state.night_nodes.back())
	var boss_depth = int(boss_node.get("depth", -1))
	var boss_prior_count = 0
	for node_variant in state.night_nodes:
		if int(_ensure_dict(node_variant).get("depth", -1)) == boss_depth - 1:
			boss_prior_count += 1
	_expect(str(boss_node.get("kind", "")) == "boss", "day2 terminal node is the shared boss")
	_expect(_ensure_array(boss_node.get("prev", [])).size() == boss_prior_count, "every route converges on the terminal boss")
	state.hp = 1
	state.run_mode = "normal"
	director._finish_night()
	_expect(state.day == 3, "finishing night advances to the next day")
	_expect(state.hp == state.max_hp, "starting a new day fully restores HP")

func _test_card_roster_distribution() -> void:
	var director = RunDirector.new()
	var counts = {"attack":0, "skill":0, "power":0}
	for card_variant in director.data.cards:
		var card_type = str(_ensure_dict(card_variant).get("type", ""))
		if counts.has(card_type):
			counts[card_type] = int(counts[card_type]) + 1
	_expect(int(counts.attack) == 34, "card roster has 34 attacks")
	_expect(int(counts.skill) == 34, "card roster has 34 skills")
	_expect(int(counts.power) == 15, "card roster has 15 powers")

func _test_enemy_roster_distribution() -> void:
	var director = RunDirector.new()
	_expect(director.data.common_enemies.size() == 26, "enemy roster has 26 common enemies")
	_expect(director.data.elite_enemies.size() == 17, "enemy roster has 17 elite enemies")
	_expect(director.data.bosses.size() == 20, "boss roster has 9 leaders and 11 dedicated adds")
	_expect(director.data.encounter_templates.size() == 45, "encounter roster has 45 templates")

func _test_reward_pool_and_encounter_gates() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	for starter_id in ["atk_strike", "def_defend"]:
		_expect(bool(director.data.get_card(starter_id).get("reward_excluded", false)), "%s is excluded from card rewards" % starter_id)
	var rng = RandomNumberGenerator.new()
	rng.seed = 9123
	var choices = director.data.random_reward_cards(rng, 12, "weighted", {"day":1,"owned_unique_power_ids":["pwr_waking"]})
	for card_variant in choices:
		var card = _ensure_dict(card_variant)
		_expect(not (str(card.get("type", "")) == "power" and str(card.get("rarity", "")) == "rare"), "rare powers are gated before day 3")
		_expect(str(card.get("id", "")) != "pwr_waking", "owned unique power is excluded from rewards")
		_expect(not ["atk_strike", "def_defend"].has(str(card.get("id", ""))), "starter strike and guard are excluded from rewards")
	for _i in range(20):
		var trio = director.data.random_reward_cards(rng, 3, "weighted", {"day":4,"owned_unique_power_ids":[]})
		var types = {}
		for card_variant in trio:
			types[str(_ensure_dict(card_variant).get("type", ""))] = true
		_expect(types.size() >= 2, "three-card rewards contain at least two card types")
	var gated = director.data.get_encounter_template("common_power_pressure_four")
	state.day = 1
	_expect(not director._encounter_template_is_available(gated), "power-reactive template is gated in early days")
	state.day = 6
	state.deck.append(director.data.get_card("pwr_first_motion"))
	_expect(director._encounter_template_is_available(gated), "power-reactive template unlocks with a power card")

func _test_card_reward_choice_count() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 1, {}, true)
	_expect(director._reward_choice_count(3) == 3, "card rewards default to three choices during the tutorial")
	state.relics.append("elite_old_key")
	_expect(director._reward_choice_count(3) == 4, "old key increases card rewards from three to four choices")

func _test_common_encounter_day_bands() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.deck.append(director.data.get_card("pwr_first_motion"))
	var enemy_sets = {}
	var weighted_counts = {}
	for day in range(1, 7):
		state.day = day
		var enemy_ids = {}
		var weighted_count = 0.0
		var total_weight = 0.0
		for template_variant in _ensure_array(director.data.encounter_templates_by_kind.get("common", [])):
			var template = _ensure_dict(template_variant)
			if not director._encounter_template_is_available(template):
				continue
			var weight = float(template.get("weight", 1.0))
			var slots = _ensure_array(template.get("slots", []))
			weighted_count += float(slots.size()) * weight
			total_weight += weight
			for slot_variant in slots:
				enemy_ids[str(_ensure_dict(slot_variant).get("enemy_id", ""))] = true
		enemy_sets[day] = enemy_ids
		weighted_counts[day] = weighted_count / maxf(1.0, total_weight)
	_expect(_same_string_set(_ensure_dict(enemy_sets[1]), _ensure_dict(enemy_sets[2])), "day1 and day2 use the same common enemy roster")
	_expect(_same_string_set(_ensure_dict(enemy_sets[3]), _ensure_dict(enemy_sets[4])), "day3 and day4 use the same common enemy roster")
	_expect(_same_string_set(_ensure_dict(enemy_sets[5]), _ensure_dict(enemy_sets[6])), "day5 and day6 use the same common enemy roster")
	_expect(not _sets_overlap(_ensure_dict(enemy_sets[1]), _ensure_dict(enemy_sets[3])), "day3 common enemies do not reuse day1-2 enemies")
	_expect(not _sets_overlap(_ensure_dict(enemy_sets[3]), _ensure_dict(enemy_sets[5])), "day5 common enemies do not reuse day3-4 enemies")
	_expect(float(weighted_counts[2]) > float(weighted_counts[1]), "day2 common encounters have more enemies than day1")
	_expect(float(weighted_counts[4]) > float(weighted_counts[3]), "day4 common encounters have more enemies than day3")
	_expect(float(weighted_counts[6]) > float(weighted_counts[5]), "day6 common encounters have more enemies than day5")

func _test_day2_elite_encounter_pool() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 2
	var available = []
	for template_variant in _ensure_array(director.data.encounter_templates_by_kind.get("elite", [])):
		var template = _ensure_dict(template_variant)
		if director._encounter_template_is_available(template):
			available.append(template)
	_expect(available.size() == 2, "day2 elite pool has exactly two formations")
	var used_enemy_ids = {}
	for template_variant in available:
		var template = _ensure_dict(template_variant)
		var slots = _ensure_array(template.get("slots", []))
		_expect(slots.size() >= 2, "day2 elite formation %s is not a single-enemy fallback" % str(template.get("id", "")))
		for slot_variant in slots:
			var enemy_id = str(_ensure_dict(slot_variant).get("enemy_id", ""))
			_expect(not used_enemy_ids.has(enemy_id), "day2 elite formations use distinct enemy rosters: %s" % enemy_id)
			used_enemy_ids[enemy_id] = true

func _same_string_set(left: Dictionary, right: Dictionary) -> bool:
	if left.size() != right.size():
		return false
	for key_variant in left.keys():
		if not right.has(str(key_variant)):
			return false
	return true

func _sets_overlap(left: Dictionary, right: Dictionary) -> bool:
	for key_variant in left.keys():
		if right.has(str(key_variant)):
			return true
	return false

func _test_reading_progress() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.phase = "event"
	state.current_event = {"id": "ev_book_select"}
	director.choose_book("book_sleep")
	_expect(int(state.book_progress.get("book_sleep", 0)) == 1, "reading can start with book_sleep")
	_expect(_log_contains(state.log, "眠るための手順"), "book_sleep first read uses book text")
	_expect(director.data.book_title("book_key") == "鍵と境界", "book_key title comes from book data")
	state.phase = "event"
	state.current_event = {"id": "ev_book_select"}
	director.choose_book("book_key")
	state.phase = "event"
	state.current_event = {"id": "ev_book_select"}
	director.choose_book("book_key")
	_expect(state.completed_books.has("book_key"), "book_key completes after two reads")
	_expect(bool(state.flags.get("run_book_key_complete", false)), "book_key completion flag is set")
	_expect(state.relics.has("book_key_bookmark"), "book_key completion grants its dedicated relic")
	_expect(_deck_has_card(state.deck, "mem_returning_key"), "book_key completion grants its exclusive memory card")
	_expect(not _deck_has_card(state.deck, "mem_keyhole"), "book_key completion no longer grants the event memory card")
	_expect(state.mp == 39, "book progress is per book and book_key gives two reads MP +4 plus completion MP +15")
	_expect(_log_contains(state.log, "自分自身へ戻るための鍵"), "book_key completion uses completion text")
	_expect(_log_contains(state.log, "専用レリック『境界の鍵栞』"), "book completion log clearly names the dedicated relic")
	director._complete_book("book_sleep")
	director._complete_book("book_mirror")
	_expect(_deck_has_card(state.deck, "mem_morning_breath"), "book_sleep completion grants its exclusive memory card")
	_expect(_deck_has_card(state.deck, "mem_unwounded_world"), "book_mirror completion grants its exclusive memory card")
	_expect(bool(state.flags.get("run_all_books_complete_hint", false)) and _log_contains(state.log, "三枚の栞が、逆向きにページをめくっている"), "completing all books reveals the secret backflow hint once")
	_expect(not _deck_has_card(state.deck, "skl_shallow_sleep"), "book_sleep completion no longer grants the regular skill card")
	_expect(not _deck_has_card(state.deck, "mem_mirror_shard"), "book_mirror completion no longer grants the event memory card")
	var legacy_state = RunState.new()
	var legacy_director = RunDirector.new()
	legacy_director.setup(legacy_state, _slot(1), false)
	legacy_state.reset(legacy_director.data.run_config, legacy_director.data.starting_deck(), 2, {})
	legacy_state.completed_books = ["book_sleep"]
	legacy_director._normalize_completed_book_relics()
	_expect(legacy_state.relics.has("book_sleep_bookmark"), "completed books in old saves receive their relic")
	for exclusive_card_id in ["mem_morning_breath", "mem_returning_key", "mem_unwounded_world"]:
		var exclusive_card = director.data.get_card(exclusive_card_id)
		_expect(not exclusive_card.is_empty(), "%s is defined" % exclusive_card_id)
		_expect(str(exclusive_card.get("type", "")) == "memory", "%s is a memory card" % exclusive_card_id)
		_expect(str(exclusive_card.get("rarity", "")) == "memory", "%s uses memory rarity" % exclusive_card_id)
		_expect(bool(exclusive_card.get("reward_excluded", false)), "%s is excluded from random rewards" % exclusive_card_id)
	var memory_rewards = director.data.random_reward_cards(RandomNumberGenerator.new(), 20, "memory")
	for exclusive_card_id in ["mem_morning_breath", "mem_returning_key", "mem_unwounded_world"]:
		_expect(not _deck_has_card(memory_rewards, exclusive_card_id), "%s cannot appear in random memory rewards" % exclusive_card_id)

func _test_memory_choice_effects() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	for day in [2, 4, 6]:
		var loop1_memory = director.data.memory_choice_for_day(day, 1)
		var loop2_memory = director.data.memory_choice_for_day(day, 2)
		_expect(str(loop1_memory.get("prompt_lines", [])) != str(loop2_memory.get("prompt_lines", [])), "memory prompt differs by loop on Day%d" % day)
		for choice_id in ["seal", "touch", "write"]:
			var loop1_choice = _ensure_dict(_ensure_dict(loop1_memory.get("choices", {})).get(choice_id, {}))
			var loop2_choice = _ensure_dict(_ensure_dict(loop2_memory.get("choices", {})).get(choice_id, {}))
			_expect(str(loop1_choice.get("label", "")) != str(loop2_choice.get("label", "")), "memory %s label differs by loop on Day%d" % [choice_id, day])
	var loop1_day6_text = str(director.data.memory_choice_for_day(6, 1))
	var loop2_day6_text = str(director.data.memory_choice_for_day(6, 2))
	_expect(not _text_has_any(loop1_day6_text, ["病院", "病室", "病棟", "看護師", "医師", "診察", "退院", "消毒液", "点滴"]), "loop1 Day6 memory choice does not reveal the hospital")
	_expect(_text_has_any(loop2_day6_text, ["病室", "病院"]), "loop2 Day6 memory choice names the hospital setting")
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 2
	state.phase = "memory_choice"
	state.st = 30
	state.mp = 10
	state.touch_count = 0
	state.distortion = 0
	state.current_node_index = -1
	state.pending_memory_boss = {
		"name": "テストの記憶",
		"victory_memory_choice": {
			"touch": {
				"flag": "mf_test",
				"get_card": "mem_white_light"
			}
		}
	}
	director.resolve_memory_choice("touch")
	_expect(state.mp == 25, "touch adds MP +15")
	_expect(state.touch_count == 1, "touch increments Touch")
	_expect(state.distortion == 1, "touch adds Distortion +1")
	_expect(state.st == 75, "touch adds 逆流値 +45")
	_expect(bool(state.flags.get("mf_day2_touched_truth", false)), "touch applies day-specific memory flag")
	_expect(state.memory_choices.size() == 1 and str(state.memory_choices[0].get("choice", "")) == "touch", "memory choice history is saved")

func _test_backflow_energy_and_reservation() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 5
	state.phase = "battle"
	state.battle = {"energy": 3, "active_powers": []}
	director._clear_leftover_energy()
	_expect(state.st == 15, "unused energy adds 逆流値 multiplied by current day")
	_expect(int(state.battle.get("energy", -1)) == 0, "unused energy is cleared at turn end")
	state.st = 0
	state.battle = {"energy": 3, "active_powers": [{"power": {"carry_energy": 1}}]}
	director._clear_leftover_energy()
	_expect(state.st == 10, "carried energy is excluded from unused energy 逆流値")
	_expect(int(state.battle.get("carried_energy", 0)) == 1, "carry power preserves its allowed energy")
	state.phase = "event"
	state.st = 95
	director._change_st(10)
	_expect(state.st == 5, "backflow threshold keeps overflow 逆流値")
	_expect(state.pending_backflow_count == 1, "backflow reached outside battle is reserved")
	_expect(state.backflow_total_count == 1, "backflow threshold increments cumulative count before resolution")
	var restored = RunState.new()
	restored.from_dict(state.to_dict())
	_expect(restored.pending_backflow_count == 1, "reserved backflow survives save roundtrip")
	_expect(restored.backflow_total_count == 1, "cumulative backflow count survives save roundtrip")
	state.phase = "battle"
	state.battle = {"player_statuses": {}, "discard_pile": [], "pending_backflow_count": 0}
	director.data.backflow_events["day_weights"]["5"] = {"vulnerable": 100}
	director.enqueue_backflow_roll()
	_expect(int(state.battle.get("player_statuses", {}).get("vulnerable", 0)) == 2, "backflow applies a current-battle player debuff")
	_expect(state.backflow_trigger_serial == 1, "backflow increments the presentation trigger")

func _test_final_route_thresholds() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 7
	state.loop_index = 2
	state.distortion = 5
	state.mp = 0
	state.backflow_total_count = 7
	state.touch_count = 2
	state.flags["run_book_key_complete"] = true
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "true", "TRUE route accepts seven backflows, Touch 2, Distortion 5 without MP gate")
	state.backflow_total_count = 8
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) != "true", "TRUE route rejects eight backflows")
	state.backflow_total_count = 7
	state.retire_count = 1
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "true", "TRUE route accepts one retire")
	state.retire_count = 2
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) != "true", "TRUE route rejects two retires")
	state.retire_count = 0
	state.flags["run_book_key_complete"] = false
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) != "true", "TRUE route requires book_key completion")
	state.flags["run_book_key_complete"] = true
	state.distortion = 9
	state.backflow_total_count = 14
	state.touch_count = 0
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "normal", "NORMAL route accepts fourteen backflows and Distortion 9")
	state.backflow_total_count = 15
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) != "normal", "NORMAL route rejects fifteen backflows")
	state.distortion = 10
	state.backflow_total_count = 24
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "fiction", "fiction route accepts twenty-four backflows and Distortion 10")
	state.backflow_total_count = 25
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "", "twenty-five backflows force an instant ending")
	state.distortion = 12
	state.completed_books = ["book_sleep", "book_key", "book_mirror"]
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "secret", "all books, Distortion 12, and twenty-five backflows unlock the secret ending")
	state.completed_books = ["book_sleep", "book_key"]
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "", "the secret ending requires all three books")
	state.completed_books = ["book_sleep", "book_key", "book_mirror"]
	state.distortion = 11
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "", "the secret ending requires Distortion 12")
	state.distortion = 12
	state.backflow_total_count = 24
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "fiction", "the secret ending requires twenty-five backflows")
	var day6_state = RunState.new()
	var day6_director = RunDirector.new()
	day6_director.setup(day6_state, _slot(2), false)
	day6_state.reset(day6_director.data.run_config, day6_director.data.starting_deck(), 2, {})
	day6_state.day = 6
	day6_state.distortion = 5
	day6_state.backflow_total_count = 7
	day6_state.touch_count = 2
	day6_state.flags["run_book_key_complete"] = true
	_expect(day6_director._resolve_day6_ending_or_unlock_day7(), "TRUE conditions unlock Day7 after Day6")
	_expect(day6_state.final_route_locked == "true", "Day6 locks the TRUE route")
	var normal_state = RunState.new()
	var normal_director = RunDirector.new()
	normal_director.setup(normal_state, _slot(3), false)
	normal_state.reset(normal_director.data.run_config, normal_director.data.starting_deck(), 2, {})
	normal_state.day = 6
	normal_state.distortion = 5
	normal_state.backflow_total_count = 8
	_expect(not normal_director._resolve_day6_ending_or_unlock_day7(), "NORMAL does not unlock Day7")
	_expect(normal_state.ending_id == "ed_normal_clear", "NORMAL ends immediately after Day6")
	var secret_state = RunState.new()
	var secret_director = RunDirector.new()
	secret_director.setup(secret_state, _slot(4), false)
	secret_state.reset(secret_director.data.run_config, secret_director.data.starting_deck(), 2, {})
	secret_state.day = 6
	secret_state.distortion = 12
	secret_state.backflow_total_count = 25
	secret_state.completed_books = ["book_sleep", "book_key", "book_mirror"]
	_expect(not secret_director._resolve_day6_ending_or_unlock_day7(), "SECRET resolves immediately after Day6")
	_expect(secret_state.ending_id == "ed_secret_margin", "SECRET takes priority over the backflow BAD ending")
	_expect(secret_state.ending_title == "SECRET END・余白の外" and secret_state.ending_text.contains("自分で最初の一行を書く"), "SECRET loads its dedicated title and ending text")
	secret_director.delete_saved_run(_slot(4))
	_expect(director._final_prelude_text("true").contains("白い扉"), "TRUE final prelude points to white door")
	_expect(director._final_prelude_text("normal").contains("全部を思い出せなくても"), "NORMAL final prelude points to unresolved survival")
	_expect(director._final_prelude_text("fiction").contains("街は完成している"), "FICTION final prelude points to completed town")
	_expect(not director._final_prelude_text("fiction").contains("FICTION"), "final prelude does not display route id")

func _test_save_migration_shape() -> void:
	var manager = SaveManager.new()
	var migrated = manager.normalize_payload({
		"version": 5,
		"loop_index": 2,
		"persistent_memory_flags": {"mf_test": true},
		"state": {
			"day": 3,
			"phase": "night_map",
			"loop_index": 2,
			"hp": 44,
			"max_hp": 70,
			"mp": 21,
			"ap": 99,
			"seen_events": {"ev_legacy_seen": true},
			"st": 12
		}
	}, 1)
	_expect(migrated.has("profile") and migrated.has("run") and migrated.has("meta"), "legacy save migrates to profile/run/meta")
	_expect(not migrated.get("run", {}).has("ap"), "legacy AP is ignored during migration")
	_expect(int(migrated.get("profile", {}).get("loop_index", 0)) == 2, "legacy loop index migrates to profile")
	_expect(bool(migrated.get("profile", {}).get("persistent_memory_flags", {}).get("mf_test", false)), "legacy persistent flags migrate to profile")
	_expect(migrated.get("profile", {}).has("tutorial_cleared"), "legacy profile gets tutorial_cleared")
	_expect(migrated.get("profile", {}).has("tutorial_unlocked"), "legacy profile gets tutorial_unlocked")
	_expect(migrated.get("profile", {}).has("seen_endings"), "legacy profile gets seen_endings")
	_expect(migrated.get("profile", {}).has("seen_event_ids"), "legacy profile gets seen event IDs")
	_expect(migrated.get("profile", {}).get("seen_event_ids", []).has("ev_legacy_seen"), "legacy run event history migrates to the profile")
	_expect(migrated.get("profile", {}).has("run_history"), "legacy profile gets run history")
	_expect(migrated.get("profile", {}).has("statistics"), "legacy profile gets statistics")
	_expect(str(migrated.get("meta", {}).get("phase", "")) == "night_map", "legacy state summary migrates to meta")

func _test_save_version_matrix() -> void:
	var manager = SaveManager.new()
	for version in range(1, SaveManager.SAVE_VERSION + 1):
		var payload = {
			"version": version,
			"profile": {"loop_index": 2, "persistent_memory_flags": {}, "seen_endings": ["ed_hospital", "ed_hospital"], "run_history": [{"loop_index": 2, "group": "loop2", "ending_id": "ed_normal_clear", "ending_title": "NORMAL END", "active_play_seconds": 600.0, "battle_count": 20}]},
			"run": {"day": version, "phase": "day", "hp": 50, "max_hp": 70, "mp": 20, "seen_events": {"ev_matrix_seen": true}},
			"meta": {}
		}
		var normalized = manager.normalize_payload(payload, _slot(1))
		_expect(int(normalized.get("version", 0)) == SaveManager.SAVE_VERSION, "save version %d normalizes to current version" % version)
		_expect(int(normalized.get("run", {}).get("day", 0)) == version, "save version %d preserves run payload" % version)
		_expect(_array_count(normalized.get("profile", {}).get("seen_endings", []), "ed_hospital") == 1, "save version %d normalizes duplicate endings" % version)
		_expect(normalized.get("profile", {}).has("seen_event_ids"), "save version %d adds seen event IDs" % version)
		_expect(normalized.get("profile", {}).get("seen_event_ids", []).has("ev_matrix_seen"), "save version %d migrates run event history" % version)
		_expect(normalized.get("profile", {}).has("run_history"), "save version %d adds run history" % version)
		_expect(str(normalized.get("profile", {}).get("run_history", [])[0].get("ending_title", "")) == "NORMAL END", "save version %d preserves run history ending title" % version)
		_expect(int(normalized.get("profile", {}).get("run_history", [])[0].get("retire_count", 0)) == -1, "save version %d keeps legacy run-history Retire unavailable" % version)
	var malformed_history = manager.normalize_payload({
		"version": SaveManager.SAVE_VERSION,
		"profile": {"run_history": [
			{"retire_count": -3},
			{"retire_count": "invalid"},
			{"retire_count": 2}
		]},
		"run": {"day": 1, "phase": "day"},
		"meta": {}
	}, _slot(1)).get("profile", {}).get("run_history", [])
	_expect(int(malformed_history[0].get("retire_count", 0)) == -1 and int(malformed_history[1].get("retire_count", 0)) == -1, "malformed or negative history Retire values stay unavailable")
	_expect(int(malformed_history[2].get("retire_count", -1)) == 2, "valid history Retire value survives normalization")

func _test_rng_state_survives_continue() -> void:
	var slot_id = _slot(8)
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, slot_id, false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	director.rng.seed = 912345678
	# Advance beyond the seed so the serialized value exercises the full RNG state.
	director.rng.randi()
	var checkpoint_rng_state = director.rng.state
	_expect(director.save_run(), "RNG checkpoint save succeeds")
	var payload = director.save_manager.load_game(slot_id)
	_expect(typeof(payload.get("profile", {}).get("rng_state", null)) == TYPE_STRING, "RNG state is serialized losslessly as text")
	_expect(str(payload.get("profile", {}).get("rng_state", "")) == str(checkpoint_rng_state), "saved RNG state preserves the exact 64-bit value")
	var expected_rewards = director.data.random_reward_cards(director.rng, 3, "weighted", {"day":4,"owned_unique_power_ids":[]})

	var restored_state = RunState.new()
	var restored_director = RunDirector.new()
	restored_director.setup(restored_state, slot_id, true)
	_expect(restored_director.rng.state == checkpoint_rng_state, "Continue restores the gameplay RNG position")
	var restored_rewards = restored_director.data.random_reward_cards(restored_director.rng, 3, "weighted", {"day":4,"owned_unique_power_ids":[]})
	_expect(restored_rewards == expected_rewards, "the same action after Continue produces the same random result")
	restored_director.delete_saved_run(slot_id)

func _test_save_manager_repeated_writes() -> void:
	var manager = SaveManager.new()
	var slot_id = _slot(2)
	manager.delete_save(slot_id)
	for i in range(8):
		var ok = manager.save_game({
			"profile": {
				"loop_index": 1,
				"persistent_memory_flags": {},
				"tutorial_cleared": false,
				"seen_endings": [],
				"statistics": {}
			},
			"run": {
				"day": mini(i + 1, RunState.MAX_DAY),
				"phase": "day",
				"loop_index": 1,
				"hp": 70 - i,
				"max_hp": 70,
				"mp": 10 + i,
				"st": i
			},
			"meta": {}
		}, slot_id)
		_expect(ok, "save manager repeated write succeeds")
	var payload = manager.load_game(slot_id)
	_expect(int(payload.get("run", {}).get("hp", 0)) == 63, "save manager keeps the eighth write even when the day is unchanged")
	_expect(not _slot_has_temp_files(slot_id), "save manager cleans temp files")
	manager.delete_save(slot_id)

func _test_save_manager_dev_slots_are_isolated() -> void:
	var manager = SaveManager.new()
	var first_slot = _slot(1)
	var second_slot = _slot(2)
	manager.delete_save(first_slot)
	manager.delete_save(second_slot)
	manager.save_game({"run": {"day": 2}, "profile": {}, "meta": {}}, first_slot)
	manager.save_game({"run": {"day": 6}, "profile": {}, "meta": {}}, second_slot)
	_expect(int(manager.load_game(first_slot).get("run", {}).get("day", 0)) == 2, "first dev save slot keeps its own payload")
	_expect(int(manager.load_game(second_slot).get("run", {}).get("day", 0)) == 6, "second dev save slot keeps its own payload")
	_expect(first_slot != second_slot, "dev save slot ids are distinct")
	manager.delete_save(first_slot)
	manager.delete_save(second_slot)

func _test_save_manager_recovers_corrupt_primary() -> void:
	var manager = SaveManager.new()
	manager.suppress_recovery_warning = true
	var slot_id = _slot(5)
	manager.delete_save(slot_id)
	manager.save_game({"run": {"day": 2}, "profile": {}, "meta": {}}, slot_id)
	manager.save_game({"run": {"day": 6}, "profile": {}, "meta": {}}, slot_id)
	var primary_path = manager._slot_path(slot_id)
	var file = FileAccess.open(primary_path, FileAccess.WRITE)
	file.store_string("{broken")
	file = null
	var recovered = manager.load_game(slot_id)
	_expect(int(recovered.get("run", {}).get("day", 0)) == 2, "corrupt primary save recovers previous backup")
	manager.delete_save(slot_id)
	_expect(not FileAccess.file_exists(manager._backup_slot_path(slot_id)), "deleting save removes backup")

func _test_forced_event_queue_survives_reload() -> void:
	var slot_id = _slot(3)
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, slot_id, false)
	director.delete_saved_run(slot_id)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.pending_forced_events = ["ev_night_hallway", "ev_night_bed"]
	state.pending_forced_event_id = "ev_night_hallway"
	director.save_run()

	var restored_state = RunState.new()
	var restored_director = RunDirector.new()
	restored_director.setup(restored_state, slot_id, true)
	_expect(restored_state.pending_forced_events == ["ev_night_hallway", "ev_night_bed"], "forced event queue survives save reload without immediate resolution")
	_expect(restored_director._consume_pending_forced_event() == "ev_night_hallway", "restored forced events keep first-in order")
	_expect(restored_director._consume_pending_forced_event() == "ev_night_bed", "restored forced events keep second-in order")
	_expect(restored_state.pending_forced_event_id == "", "forced event alias clears after queue consumption")
	restored_director.delete_saved_run(slot_id)

func _test_pending_run_effects_survive_reload() -> void:
	var slot_id = _slot(4)
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, slot_id, false)
	director.delete_saved_run(slot_id)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.phase = "card_delete"
	state.pending_return_phase = "shop"
	state.pending_delete_choices = [0]
	state.pending_shop_remove_cost = 7
	state.pending_enemy_warps = [{"block": 8}, {"fury": 2}]
	state.pending_enemy_warp = {"block": 8}
	state.night_start_heal_bonus = 5
	state.first_battle_block_bonus = 6
	state.reward_choice_bonus = 2
	state.elite_reward_boost = 1
	director.save_run()

	var restored_state = RunState.new()
	var restored_director = RunDirector.new()
	restored_director.setup(restored_state, slot_id, true)
	_expect(restored_state.phase == "card_delete" and restored_state.pending_return_phase == "shop", "card delete return phase survives reload")
	_expect(restored_state.pending_delete_choices.size() == 1 and int(restored_state.pending_delete_choices[0]) == 0 and restored_state.pending_shop_remove_cost == 7, "shop delete choice and cost survive reload")
	_expect(restored_state.night_start_heal_bonus == 5 and restored_state.first_battle_block_bonus == 6, "night heal and battle block bonuses survive reload")
	_expect(restored_state.reward_choice_bonus == 2 and restored_state.elite_reward_boost == 1, "reward bonuses survive reload")
	var first_warp = restored_director._consume_pending_enemy_warp()
	var second_warp = restored_director._consume_pending_enemy_warp()
	_expect(int(first_warp.get("block", 0)) == 8, "first enemy warp survives reload in order")
	_expect(int(second_warp.get("fury", 0)) == 2, "second enemy warp survives reload in order")
	_expect(restored_state.pending_enemy_warp.is_empty(), "enemy warp alias clears after queue consumption")
	restored_director.delete_saved_run(slot_id)

func _test_all_phase_payloads_roundtrip() -> void:
	var phase_fixtures = [
		{"phase": "event", "current_event": {"id": "ev_night_bed"}, "pending_return_phase": "night_map", "pending_advance_node": true},
		{"phase": "day", "day_actions_left": 1, "day_actions_used": ["book"]},
		{"phase": "shop", "shop_card_offers": [{"id": "atk_strike"}], "shop_relic_offers": [{"id": "shop_small_compass"}]},
		{"phase": "night_map", "night_nodes": [{"available": true}], "night_frontier": [0], "current_node_index": 0},
		{"phase": "rest", "pending_return_phase": "night_map", "pending_advance_node": true},
		{"phase": "final_choice", "final_route_locked": "true"},
		{"phase": "battle", "battle": {"kind": "common", "turn": 3, "enemies": [{"hp": 8, "alive": true}]}},
		{"phase": "card_reward", "pending_card_choices": [{"id": "atk_strike"}], "pending_return_phase": "night_map"},
		{"phase": "relic_reward", "pending_relic_choices": [{"id": "shop_small_compass"}], "pending_return_phase": "night_map"},
		{"phase": "card_delete", "pending_delete_choices": [2], "pending_return_phase": "shop", "pending_shop_remove_cost": 4},
		{"phase": "memory_choice", "pending_memory_boss": {"id": "boss2_night_nurse"}},
		{"phase": "ended", "ending_id": "ed_normal_clear", "ending_title": "normal"}
	]
	for fixture_variant in phase_fixtures:
		var fixture = _ensure_dict(fixture_variant)
		var state = RunState.new()
		state.reset({}, [], 2, {})
		for key_variant in fixture.keys():
			state.set(str(key_variant), fixture[key_variant])
		var restored = RunState.new()
		restored.from_dict(state.to_dict())
		for key_variant in fixture.keys():
			var key = str(key_variant)
			_expect(restored.get(key) == fixture[key_variant], "phase %s restores field %s" % [str(fixture.get("phase", "")), key])

func _test_active_playtime_roundtrip() -> void:
	var state = RunState.new()
	state.reset({}, [], 3, {})
	state.active_play_seconds = 754.5
	state.phase_play_seconds = {"battle": 420.25, "event": 120.5, "day": 80.0}
	state.run_battle_count = 12
	state.run_battle_kinds = {"common": 7, "elite": 2, "boss": 3}
	var restored = RunState.new()
	restored.from_dict(state.to_dict())
	_expect(is_equal_approx(restored.active_play_seconds, 754.5), "active playtime survives state roundtrip")
	_expect(is_equal_approx(float(restored.phase_play_seconds.get("battle", 0.0)), 420.25), "phase playtime survives state roundtrip")
	_expect(restored.run_battle_count == 12 and int(restored.run_battle_kinds.get("common", 0)) == 7, "run battle counts survive state roundtrip")

func _test_run_mode_roundtrip_and_routes() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	var slot_id = _slot(7)
	director.setup(state, slot_id, false)
	director.delete_saved_run(slot_id)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {}, false, "normal")
	var normal_lengths = [6, 5, 7, 6, 8, 7, 8]
	for day_index in range(normal_lengths.size()):
		_expect(director.night_template_tokens(day_index + 1).size() == normal_lengths[day_index], "Normal uses the base route length for Day%d" % (day_index + 1))
	var restored = RunState.new()
	restored.from_dict(state.to_dict())
	_expect(restored.run_mode == "normal", "Normal run mode survives state roundtrip")
	director.loop_index = 2
	director.save_run()
	var saved_payload = director.save_manager.load_game(slot_id)
	_expect(str(_ensure_dict(saved_payload.get("run", {})).get("run_mode", "")) == "normal", "save payload retains Normal mode")
	_expect(str(_ensure_dict(saved_payload.get("meta", {})).get("run_mode", "")) == "normal", "save metadata retains Normal mode")
	state.ending_title = "mode test"
	state.retire_count = 2
	director._record_run_history("ed_normal_clear")
	_expect(str(_ensure_dict(director.run_history.back()).get("run_mode", "")) == "normal", "completed-run history retains the selected mode")
	_expect(int(_ensure_dict(director.run_history.back()).get("retire_count", -1)) == 2, "completed-run history retains the Retire count")
	director.run_history = [
		{"run_mode": "normal", "group": "loop2", "ending_id": "ed_normal_clear", "retire_count": 0},
		{"run_mode": "normal", "group": "loop2", "ending_id": "ed_bad1", "retire_count": 2},
		{"run_mode": "normal", "group": "loop3_plus", "ending_id": "ed_secret_margin", "retire_count": -1},
		{"run_mode": "hard", "group": "loop2", "ending_id": "ed_fiction_clear", "retire_count": 1},
		{"run_mode": "hard", "group": "tutorial", "ending_id": "ed_hospital", "retire_count": 3}
	]
	var normal_summary = director.run_history_mode_summary("normal")
	_expect(int(normal_summary.get("count", 0)) == 3 and int(normal_summary.get("clear_count", 0)) == 2, "Normal history summary counts main-game clears separately")
	_expect(is_equal_approx(float(normal_summary.get("clear_rate", 0.0)), 2.0 / 3.0), "Normal history summary calculates clear rate")
	_expect(int(normal_summary.get("retire_sample_count", 0)) == 2 and is_equal_approx(float(normal_summary.get("retire_count", 0.0)), 1.0), "Normal history summary excludes unavailable Retire samples")
	var hard_summary = director.run_history_mode_summary("hard")
	_expect(int(hard_summary.get("count", 0)) == 1 and int(hard_summary.get("clear_count", 0)) == 1, "Hard history summary excludes tutorial rows")

	state.reset(director.data.run_config, director.data.starting_deck(), 2, {}, false, "hard")
	var hard_lengths = [7, 6, 8, 7, 9, 8, 9]
	for day_index in range(hard_lengths.size()):
		_expect(director.night_template_tokens(day_index + 1).size() == hard_lengths[day_index], "Hard preserves the extended route length for Day%d" % (day_index + 1))
	var legacy_payload = state.to_dict()
	legacy_payload.erase("run_mode")
	restored.from_dict(legacy_payload)
	_expect(restored.run_mode == "hard", "legacy run payload defaults to Hard")

	for mode in ["normal", "hard"]:
		state.reset(director.data.run_config, director.data.starting_deck(), 3, {}, false, mode)
		var repeat_lengths = [5, 5, 6, 5, 7, 6, 7]
		for day_index in range(repeat_lengths.size()):
			_expect(director.night_template_tokens(day_index + 1).size() == repeat_lengths[day_index], "%s keeps the existing Loop3 route length for Day%d" % [mode, day_index + 1])
	director.begin_new_run(false, false, "unknown")
	_expect(state.run_mode == "normal", "an unknown explicit New Game mode falls back to Normal")
	director.delete_saved_run(slot_id)

func _test_run_mode_balance_modifiers() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(7), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {}, false, "normal")
	var normal_enemy = director._make_enemy_state({"name": "Normal HP test"}, 41, 1, "front", "center")
	_expect(int(normal_enemy.get("max_hp", 0)) == 35 and int(normal_enemy.get("hp", 0)) == 35, "Normal scales newly created enemy HP to eighty-five percent with ceil rounding")
	state.battle = {"discard_pile": []}
	_expect(is_equal_approx(director._enemy_damage_multiplier(), 1.0), "Normal keeps the standard enemy damage multiplier")
	state.hp = state.max_hp - 9
	director._start_new_day()
	_expect(state.hp == state.max_hp, "Normal fully recovers at the start of a day")

	state.reset(director.data.run_config, director.data.starting_deck(), 2, {}, false, "hard")
	var hard_enemy = director._make_enemy_state({"name": "Hard HP test"}, 41, 1, "front", "center")
	_expect(int(hard_enemy.get("max_hp", 0)) == 41, "Hard preserves authored enemy HP")
	state.battle = {"discard_pile": []}
	_expect(is_equal_approx(director._enemy_damage_multiplier(), 1.1), "Hard increases enemy damage by ten percent")
	state.battle = {"discard_pile": [{"passive_battle_mods": [{"mod": "enemy_damage_mul", "mul": 1.05, "active_if": "in_discard"}]}]}
	_expect(is_equal_approx(director._enemy_damage_multiplier(), 1.155), "Hard enemy damage combines with discard passives")
	state.hp = 30
	director._start_new_day()
	_expect(state.hp == 60, "Hard carries one quarter of missing HP into the next day")

	state.reset(director.data.run_config, director.data.starting_deck(), 2, {}, true, "hard")
	var tutorial_enemy = director._make_enemy_state({"name": "Tutorial HP test"}, 41, 1, "front", "center")
	_expect(int(tutorial_enemy.get("max_hp", 0)) == 41, "tutorial combat ignores Normal enemy HP tuning")
	state.battle = {"discard_pile": []}
	_expect(is_equal_approx(director._enemy_damage_multiplier(), 1.0), "tutorial combat ignores Hard damage tuning")
	state.hp = 30
	director._start_new_day()
	_expect(state.hp == state.max_hp, "tutorial day recovery ignores Hard tuning")

	var original_modes = director.data.run_config.get("run_modes", {}).duplicate(true)
	director.data.run_config["run_modes"] = {"normal": {}, "hard": {"enemy_hp_multiplier": 0.0, "enemy_damage_multiplier": "invalid", "next_day_missing_hp_retain": "invalid"}}
	state.tutorial_mode = false
	var malformed_enemy = director._make_enemy_state({"name": "Malformed HP test"}, 41, 1, "front", "center")
	_expect(int(malformed_enemy.get("max_hp", 0)) == 41, "missing or non-positive enemy HP tuning falls back safely")
	state.battle = {"discard_pile": []}
	_expect(is_equal_approx(director._enemy_damage_multiplier(), 1.0), "malformed Hard damage tuning falls back safely")
	state.hp = 30
	director._start_new_day()
	_expect(state.hp == state.max_hp, "malformed Hard recovery tuning falls back safely")
	director.data.run_config["run_modes"] = original_modes

	state.reset(director.data.run_config, director.data.starting_deck(), 2, {}, false, "normal")
	var mirror = {"max_hp": 170, "specials": [{"id": "mirror_self"}], "actions": {}}
	var tuned_mirror = director._configure_normal_final_boss(mirror)
	var mirror_enemy = director._make_enemy_state(tuned_mirror, int(tuned_mirror.get("max_hp", 0)), 1, "front", "center")
	_expect(int(mirror_enemy.get("max_hp", 0)) == int(ceil(float(tuned_mirror.get("max_hp", 0)) * 0.85)), "Normal final mirror configuration is HP-scaled exactly once")
	state.phase = "battle"
	state.battle = {"enemies": [mirror_enemy.duplicate(true)], "selected_enemy_index": 0}
	var loaded_hp = int(mirror_enemy.get("hp", 0))
	director._migrate_loaded_battle_formation()
	_expect(int(_ensure_dict(_ensure_array(state.battle.get("enemies", []))[0]).get("hp", 0)) == loaded_hp, "loaded active battles do not scale enemy HP again")

	state.reset(director.data.run_config, director.data.starting_deck(), 2, {}, false, "hard")
	state.phase = "battle"
	state.day = 1
	state.hp = 0
	state.battle = {"kind": "common", "discard_pile": [], "enemies": []}
	director._handle_defeat("Hard recovery test")
	_expect(state.day == 2 and state.hp == state.max_hp, "Hard defeat still starts the next day at full HP")

func _test_tutorial_day1_guided_route() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 1, {}, true)
	director._open_night_map()
	var depth_zero = []
	var depth_one = []
	for index in range(state.night_nodes.size()):
		var node = _ensure_dict(state.night_nodes[index])
		if int(node.get("depth", -1)) == 0:
			depth_zero.append(index)
		elif int(node.get("depth", -1)) == 1:
			depth_one.append(index)
	_expect(depth_zero.size() == 1 and depth_one.size() == 1, "tutorial Day1 begins with two single-path columns")
	var first_index = int(depth_zero[0]) if not depth_zero.is_empty() else -1
	var second_index = int(depth_one[0]) if not depth_one.is_empty() else -1
	if first_index < 0 or second_index < 0:
		return
	_expect(str(_ensure_dict(state.night_nodes[first_index]).get("encounter_template_id", "")) == "tutorial_day1_basic", "tutorial Day1 first node uses the basic fixed encounter")
	_expect(str(_ensure_dict(state.night_nodes[second_index]).get("encounter_template_id", "")) == "tutorial_day1_formation", "tutorial Day1 second node uses the formation fixed encounter")
	director.enter_night_node(first_index)
	_expect(state.phase == "battle" and int(state.battle.get("tutorial_step", 0)) == 1, "tutorial first battle carries the basic lesson marker")
	_expect(_ensure_array(state.battle.get("enemies", [])).size() == 1, "tutorial first battle has one fixed enemy")
	director.debug_win_battle()
	director.skip_card_reward()
	_expect(state.phase == "night_map" and _ensure_array(state.night_frontier).has(second_index), "tutorial first reward returns to the fixed second node")
	director.enter_night_node(second_index)
	var second_enemies = _ensure_array(state.battle.get("enemies", []))
	var rows = []
	var front_count = 0
	for enemy_variant in second_enemies:
		var row = str(_ensure_dict(enemy_variant).get("row", ""))
		rows.append(row)
		if row == "front":
			front_count += 1
	var opening_hand_ids = []
	for card_variant in _ensure_array(state.battle.get("hand", [])):
		var card = _ensure_dict(card_variant)
		opening_hand_ids.append(str(card.get("base_id", card.get("id", ""))))
	_expect(state.phase == "battle" and int(state.battle.get("tutorial_step", 0)) == 2, "tutorial second battle carries the formation lesson marker")
	_expect(second_enemies.size() == 3 and front_count == 2 and rows.has("back"), "tutorial second battle demonstrates two front enemies and one back enemy")
	_expect(opening_hand_ids.size() == 5 and opening_hand_ids.has("atk_line_cut"), "tutorial second battle fixes a five-card opening hand with the row attack")

func _test_tutorial_skip_start() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	var slot_id = _slot(1)
	director.setup(state, slot_id, false)
	director.delete_saved_run(slot_id)
	director.begin_new_game()
	_expect(director.is_tutorial_run(), "the first New Game starts in tutorial mode")
	director.unlock_tutorial()
	_expect(director.tutorial_unlocked, "the config unlock is recorded in the profile")
	_expect(state.loop_index == 2, "tutorial unlock starts from loop 2 rules")
	_expect(state.phase == "event", "tutorial unlock opens the main-mode day event")
	_expect(not director.is_tutorial_run(), "tutorial unlock switches to main-game rules")
	var restarted_state = RunState.new()
	var restarted_director = RunDirector.new()
	restarted_director.setup(restarted_state, slot_id, true)
	restarted_director.begin_new_game()
	_expect(restarted_director.tutorial_unlocked, "tutorial unlock survives save reload")
	_expect(not restarted_director.is_tutorial_run(), "New Game stays in main mode after tutorial unlock")
	restarted_director.delete_saved_run(slot_id)

func _test_tutorial_replay_preserves_loop_progress() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	var slot_id = _slot(2)
	director.setup(state, slot_id, false)
	director.delete_saved_run(slot_id)
	director.statistics["total_runs"] = 3
	director.loop_index = 4
	state.reset(director.data.run_config, director.data.starting_deck(), 4, {"mf_replay_test": true}, false)
	director.begin_tutorial_replay()
	_expect(state.loop_index == 4, "tutorial replay preserves the current loop ordinal")
	_expect(director.completed_loop_count() == 3, "tutorial replay preserves completed-loop count")
	_expect(director.display_loop_number() == 4, "tutorial replay keeps the displayed loop number")
	_expect(director.is_tutorial_run(), "tutorial replay enables tutorial rules outside loop 1")
	_expect(director._tutorial_day_action_locked_reason("book") != "", "tutorial replay restores tutorial day-action locks")
	_expect(director.night_template_tokens(1).size() == 6, "tutorial replay keeps the shorter route plus terminal treasure")
	var restored = RunState.new()
	restored.from_dict(state.to_dict())
	_expect(restored.tutorial_mode, "tutorial replay mode survives save roundtrip")
	director.delete_saved_run(slot_id)

func _test_new_game_keeps_tutorial_completion() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	var slot_id = _slot(3)
	director.setup(state, slot_id, false)
	director.delete_saved_run(slot_id)
	director.begin_new_run(true)
	director._finish_instant_ending("ed_hospital", "test tutorial complete")
	_expect(director.tutorial_cleared, "tutorial completion is recorded before returning to title")

	var restarted_state = RunState.new()
	var restarted_director = RunDirector.new()
	restarted_director.setup(restarted_state, slot_id, true)
	restarted_director.begin_new_game()
	_expect(restarted_director.tutorial_cleared, "New Game preserves the tutorial completion profile flag")
	_expect(restarted_state.loop_index == 2, "New Game after tutorial completion starts the main loop at loop 2")
	_expect(not restarted_director.is_tutorial_run(), "New Game after tutorial completion uses main-game rules")
	restarted_director.delete_saved_run(slot_id)

func _test_ending_profile_persistence() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	var slot_id = _slot(3)
	director.setup(state, slot_id, false)
	director.delete_saved_run(slot_id)
	director.begin_new_run(true)
	var payload = director.save_manager.load_game(slot_id)
	_expect(int(payload.get("meta", {}).get("completed_loops", -1)) == 0, "starting a run does not increment the completed-loop counter")
	_expect(int(payload.get("meta", {}).get("display_loop", 0)) == 1, "tutorial is displayed as loop 1")
	state.active_play_seconds = 600.0
	state.phase_play_seconds = {"battle": 300.0, "event": 120.0, "card_reward": 30.0}
	state.run_battle_count = 10
	state.run_battle_kinds = {"common": 6, "elite": 1, "boss": 3}
	director._finish_instant_ending("ed_hospital", "test hospital")
	payload = director.save_manager.load_game(slot_id)
	var profile = payload.get("profile", {})
	_expect(bool(profile.get("tutorial_cleared", false)), "hospital ending marks tutorial cleared")
	_expect(_array_count(profile.get("seen_endings", []), "ed_hospital") == 1, "hospital ending is saved once in seen_endings")
	var stats = profile.get("statistics", {})
	_expect(int(stats.get("total_runs", 0)) == 1, "ending increments total runs")
	_expect(int(stats.get("hospital_clear_count", 0)) == 1, "hospital ending increments hospital stat")
	var history = profile.get("run_history", [])
	_expect(history.size() == 1, "ending appends one run history entry")
	var history_item = _ensure_dict(history[0]) if not history.is_empty() else {}
	_expect(float(history_item.get("active_play_seconds", 0.0)) == 600.0 and int(history_item.get("battle_count", 0)) == 10, "run history stores playtime and battle count")
	_expect(str(history_item.get("ending_title", "")) == state.ending_title, "run history stores ending title")
	_expect(int(payload.get("meta", {}).get("completed_loops", 0)) == 1, "save summary counts a loop only after reaching an ending")
	_expect(int(payload.get("meta", {}).get("display_loop", 0)) == 1, "the tutorial ending remains displayed as loop 1")
	director._finish_instant_ending("ed_hospital", "test hospital repeat")
	payload = director.save_manager.load_game(slot_id)
	profile = payload.get("profile", {})
	stats = profile.get("statistics", {})
	_expect(_array_count(profile.get("seen_endings", []), "ed_hospital") == 1, "seen_endings does not duplicate repeated endings")
	_expect(int(stats.get("total_runs", 0)) == 2, "repeated ending still increments total runs")
	director._finish_instant_ending("ed_bad1", "test bad")
	payload = director.save_manager.load_game(slot_id)
	profile = payload.get("profile", {})
	stats = profile.get("statistics", {})
	_expect(profile.get("seen_endings", []).has("ed_bad1"), "bad ending is added to seen_endings")
	_expect(int(stats.get("bad_count", 0)) == 1, "bad ending increments bad stat")
	director.delete_saved_run(slot_id)

func _test_seen_event_profile_persistence() -> void:
	var slot_id = _slot(6)
	var event = {
		"id": "dev_repeat_event",
		"title": "repeat",
		"text": "repeat",
		"choices": [{"label": "continue", "effects": []}]
	}
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, slot_id, false)
	director.delete_saved_run(slot_id)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	director._open_event(event, "day", false)
	_expect(not bool(state.current_event.get("_seen_before", true)), "first event visit is not marked as a repeat")
	_expect(director.seen_event_ids.has("dev_repeat_event"), "opened event is recorded in the profile history")
	director.save_run()

	var restored_state = RunState.new()
	var restored_director = RunDirector.new()
	restored_director.setup(restored_state, slot_id, true)
	_expect(restored_director.seen_event_ids.has("dev_repeat_event"), "seen event history survives Continue")
	restored_director._open_event(event, "day", false)
	_expect(bool(restored_state.current_event.get("_seen_before", false)), "later event visit is marked as a repeat")
	restored_director.delete_saved_run(slot_id)

func _test_relic_pools_do_not_include_legacy_boss() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	for relic_variant in director.data.relics:
		var relic = relic_variant if typeof(relic_variant) == TYPE_DICTIONARY else {}
		_expect(str(relic.get("pool", "")) != "legacy_boss", "legacy_boss relic pool is removed")

func _test_shared_relic_distribution_and_treasure_nodes() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	var pool_counts = {"common": 0, "uncommon": 0, "rare": 0}
	for relic_variant in director.data.relics:
		var relic = _ensure_dict(relic_variant)
		if not director.data._relic_matches_source(relic, "shop"):
			continue
		var rarity = str(relic.get("rarity", ""))
		if pool_counts.has(rarity):
			pool_counts[rarity] = int(pool_counts[rarity]) + 1
	_expect(int(pool_counts.common) == 12 and int(pool_counts.uncommon) == 10 and int(pool_counts.rare) == 8, "shared shop/elite relic pool is 12 common, 10 uncommon, 8 rare")

	var source_limits = {
		"shop": {"common": Vector2(0.81, 0.87), "uncommon": Vector2(0.12, 0.18), "rare": Vector2(0.0, 0.025)},
		"elite": {"common": Vector2(0.49, 0.57), "uncommon": Vector2(0.29, 0.37), "rare": Vector2(0.10, 0.17)},
		"treasure_day5": {"common": Vector2(0.29, 0.37), "uncommon": Vector2(0.29, 0.37), "rare": Vector2(0.30, 0.38)}
	}
	for source_variant in source_limits.keys():
		var source = str(source_variant)
		var rng = RandomNumberGenerator.new()
		rng.seed = 9173
		var counts = {"common": 0, "uncommon": 0, "rare": 0}
		for _sample in range(6000):
			var choices = director.data.random_relic_choices(rng, 1, ["common", "uncommon", "rare"], source, [])
			var rarity = str(_ensure_dict(choices[0]).get("rarity", ""))
			counts[rarity] = int(counts.get(rarity, 0)) + 1
		for rarity_variant in counts.keys():
			var rarity = str(rarity_variant)
			var ratio = float(counts[rarity]) / 6000.0
			var limits = _ensure_dict(source_limits[source])
			var band = limits[rarity] as Vector2
			_expect(ratio >= band.x and ratio <= band.y, "%s %s relic rate stays in its configured band" % [source, rarity])

	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 1
	director._open_night_map()
	var final_node = _ensure_dict(state.night_nodes.back())
	_expect(str(final_node.get("kind", "")) == "treasure", "Day1 night route ends in a treasure node")
	_expect(_ensure_array(final_node.get("prev", [])).size() > 0, "terminal treasure is connected after the existing route")
	var terminal_route_kinds = []
	for node_variant in state.night_nodes:
		var node = _ensure_dict(node_variant)
		if int(node.get("depth", -1)) == int(final_node.get("depth", 0)) - 1:
			terminal_route_kinds.append(str(node.get("kind", "")))
	_expect(terminal_route_kinds.has("rest") and terminal_route_kinds.has("event"), "adding treasure preserves the existing terminal rest/event column")
	state.day = 2
	director._open_night_map()
	_expect(str(_ensure_dict(state.night_nodes.back()).get("kind", "")) != "treasure", "Day2 night route does not add a treasure node")

func _test_boss_relic_reward_adds_energy() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 2
	director._start_battle("boss", _ensure_dict(director.data.bosses_by_id.get("boss2_night_nurse", {})))
	director._on_battle_victory()
	_expect(state.phase == "card_reward", "day2 boss victory opens card reward first")
	var card_reward_state = RunState.new()
	card_reward_state.from_dict(state.to_dict())
	var card_reward_director = RunDirector.new()
	card_reward_director.setup(card_reward_state, _slot(1), false)
	card_reward_director.choose_card_reward(0)
	_expect(card_reward_state.phase == "relic_reward", "restored boss card reward continues to boss relic reward")
	_expect(not card_reward_state.pending_relic_choices.is_empty(), "day2 boss relic reward has choices")

	var relic_reward_state = RunState.new()
	relic_reward_state.from_dict(card_reward_state.to_dict())
	var relic_reward_director = RunDirector.new()
	relic_reward_director.setup(relic_reward_state, _slot(1), false)
	var energy_before = relic_reward_state.energy
	var relic_id = str(_ensure_dict(relic_reward_state.pending_relic_choices[0]).get("id", ""))
	relic_reward_director.choose_relic_reward(0)
	_expect(relic_reward_state.relics.has(relic_id), "chosen boss relic is granted after restore")
	_expect(relic_reward_state.energy == energy_before + 1, "restored day2 boss relic adds one base energy")
	_expect(relic_reward_state.phase == "memory_choice", "restored boss relic reward continues to memory choice")
	var duplicate_state = RunState.new()
	var duplicate_director = RunDirector.new()
	duplicate_director.setup(duplicate_state, _slot(1), false)
	duplicate_state.reset(duplicate_director.data.run_config, duplicate_director.data.starting_deck(), 2, {})
	duplicate_state.relics = ["boss3_blackflame_mask", "boss2_white_sheet"]
	duplicate_state.energy = 5
	duplicate_director._normalize_boss_relics_and_energy()
	_expect(duplicate_state.relics.size() == 1, "duplicate relics from the same boss day are pruned")
	_expect(duplicate_state.energy == 4, "one Day2 boss relic yields base EN 4")
	_expect(not duplicate_director._grant_relic("boss2_white_sheet"), "a second relic from the same boss day is rejected")

func _test_boss_and_final_encounter_formations() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 2
	director.debug_start_encounter_template("boss_day2_alley_formation")
	_expect(state.phase == "battle", "boss encounter formation starts")
	_expect(_ensure_array(state.battle.get("enemies", [])).size() == 2, "boss encounter formation includes its add")
	_expect(str(_ensure_dict(state.battle.get("encounter_leader", {})).get("id", "")) == "boss1_alley_shadow", "boss formation records the boss as encounter leader")
	var initial_hp = _enemy_hp_by_index(state)
	director.select_enemy_target(0)
	director._apply_battle_effect({"op": "hp_damage", "amount": 7, "target": "target"}, "player", "enemy")
	director.select_enemy_target(1)
	director._apply_battle_effect({"op": "hp_damage", "amount": 3, "target": "target"}, "player", "enemy")
	director.select_enemy_target(0)
	var switched_hp = _enemy_hp_by_index(state)
	_expect(int(switched_hp[0]) == int(initial_hp[0]) - 7, "target switching preserves boss HP independently")
	_expect(int(switched_hp[1]) == int(initial_hp[1]) - 3, "target switching preserves add HP independently")
	director.select_enemy_target(1)
	director._apply_battle_effect({"op": "hp_damage", "amount": 99, "target": "target"}, "player", "enemy")
	_expect(state.phase == "battle", "defeating a boss add does not end the encounter")
	_expect(int(_enemy_hp_by_index(state)[0]) == int(initial_hp[0]) - 7, "defeating a boss add does not damage the encounter leader")
	director.debug_win_battle()
	_expect(str(state.pending_memory_boss.get("id", "")) == "boss1_alley_shadow", "boss formation reward and memory flow use the leader")

	for route_id in ["true", "normal", "fiction"]:
		var final_state = RunState.new()
		var final_director = RunDirector.new()
		final_director.setup(final_state, _slot(1), false)
		final_state.reset(final_director.data.run_config, final_director.data.starting_deck(), 2, {})
		final_state.day = 7
		final_director.debug_start_encounter_template("final_%s_formation" % route_id)
		var enemies = _ensure_array(final_state.battle.get("enemies", []))
		_expect(enemies.size() == 3, "final %s formation has one boss and two adds" % route_id)
		var front_adds = 0
		var back_leaders = 0
		for enemy_state_variant in enemies:
			var enemy_state = _ensure_dict(enemy_state_variant)
			if str(enemy_state.get("row", "")) == "front" and not bool(enemy_state.get("is_encounter_leader", false)):
				front_adds += 1
			if str(enemy_state.get("row", "")) == "back" and bool(enemy_state.get("is_encounter_leader", false)):
				back_leaders += 1
		_expect(front_adds == 2 and back_leaders == 1, "final %s formation places two adds in front and the boss in back" % route_id)

func _test_question_relic_effects() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	var blueprints = director._night_column_blueprints("?", 2, 6)
	var has_combat = false
	for blueprint_variant in blueprints:
		if str(_ensure_dict(blueprint_variant).get("kind", "")) == "combat":
			has_combat = true
	_expect(has_combat, "question columns retain their visible combat route")

	state.relics.append("shop_small_compass")
	state.phase = "event"
	state.current_event = {
		"id": "test_ambush",
		"title": "test",
		"choices": [{"id": "risk", "label": "risk", "effects": [{"op": "event_ambush", "chance": 1.0, "kind": "common"}]}]
	}
	state.pending_return_phase = "night_map"
	state.pending_advance_node = true
	state.night_nodes = [
		{"id": "current", "depth": 0, "next": [1], "cleared": false, "available": false},
		{"id": "next", "depth": 1, "next": [], "cleared": false, "available": false}
	]
	state.current_node_index = 0
	director.resolve_event_choice(0)
	_expect(state.phase == "night_map" and state.battle.is_empty(), "small compass avoids event ambush combat")
	_expect(bool(_ensure_dict(state.night_nodes[0]).get("cleared", false)), "avoided event ambush still clears the question node")

	var ambush_state = RunState.new()
	var ambush_director = RunDirector.new()
	ambush_director.setup(ambush_state, _slot(1), false)
	ambush_state.reset(ambush_director.data.run_config, ambush_director.data.starting_deck(), 2, {})
	ambush_state.phase = "event"
	ambush_state.current_event = {
		"id": "test_ambush_without_compass",
		"title": "test",
		"choices": [{"id": "risk", "label": "risk", "effects": [{"op": "event_ambush", "chance": 1.0, "kind": "common"}]}]
	}
	ambush_state.pending_return_phase = "night_map"
	ambush_state.pending_advance_node = true
	ambush_state.night_nodes = [{"id": "current", "depth": 0, "next": [], "cleared": false, "available": false}]
	ambush_state.current_node_index = 0
	ambush_director.resolve_event_choice(0)
	_expect(ambush_state.phase == "battle" and not ambush_state.battle.is_empty(), "event ambush starts combat without the small compass")

	state.relics.append("shop_void_pendant")
	state.night_nodes = [{"base_token": "?"}]
	state.current_node_index = 0
	state.phase = "event"
	state.pending_return_phase = "night_map"
	state.pending_advance_node = true
	state.current_event = {
		"id": "test_question_event",
		"title": "test",
		"choices": [{
			"id": "mixed",
			"label": "mixed",
			"effects": [
				{"op": "mp_add", "amount": 2},
				{"op": "st_add", "amount": 20}
			]
		}]
	}
	var mp_before = state.mp
	var st_before = state.st
	director.resolve_event_choice(0)
	_expect(state.phase == "event" and bool(state.current_event.get("relic_positive_bonus", false)), "void pendant opens a second positive-only question choice")
	var restored_state = RunState.new()
	restored_state.from_dict(state.to_dict())
	var restored_director = RunDirector.new()
	restored_director.setup(restored_state, _slot(1), false)
	_expect(bool(restored_state.current_event.get("relic_positive_bonus", false)), "void pendant bonus choice survives save restore")
	restored_director.resolve_event_choice(0)
	_expect(restored_state.mp == mp_before + 4, "void pendant repeats positive MP reward")
	_expect(restored_state.st == st_before + 20, "void pendant does not repeat negative 逆流値 effect")

func _test_normal_final_mirror_special() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	var normal_boss = _ensure_dict(director.data.bosses_by_id.get("boss7_normal_self", {}))
	var tuned = director._configure_normal_final_boss(normal_boss)
	_expect(int(tuned.get("max_hp", 0)) != int(normal_boss.get("max_hp", 0)), "mirror_self special tunes normal final boss from player deck")
	var without_special = normal_boss.duplicate(true)
	without_special["specials"] = []
	var unchanged = director._configure_normal_final_boss(without_special)
	_expect(int(unchanged.get("max_hp", 0)) == int(normal_boss.get("max_hp", 0)), "normal final tuning requires mirror_self special")

func _test_multi_enemy_save_restore_and_resolution() -> void:
	var slot_id = _slot(1)
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, slot_id, false)
	director.delete_saved_run(slot_id)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 3
	director.debug_start_encounter_template("common_full_future_five")
	_expect(state.phase == "battle", "multi enemy template starts battle")
	_expect(_ensure_array(state.battle.get("enemies", [])).size() == 5, "five-slot template creates five enemies")
	director.select_enemy_target(4)
	director._add_status("enemy", "weak", 2)
	director.save_run()
	var restored_state = RunState.new()
	var restored_director = RunDirector.new()
	restored_director.setup(restored_state, slot_id, true)
	_expect(restored_state.phase == "battle", "multi enemy battle restores phase")
	_expect(str(restored_state.battle.get("encounter_template_id", "")) == "common_full_future_five", "multi enemy battle restores template id")
	_expect(_ensure_array(restored_state.battle.get("enemies", [])).size() == 5, "multi enemy battle restores all enemies")
	_expect(int(restored_state.battle.get("selected_enemy_index", -1)) == 4, "multi enemy battle restores selected enemy")
	var restored_enemies = _ensure_array(restored_state.battle.get("enemies", []))
	if restored_enemies.size() > 4:
		var restored_enemy = _ensure_dict(restored_enemies[4])
		_expect(int(_ensure_dict(restored_enemy.get("statuses", {})).get("weak", 0)) == 2, "multi enemy battle restores per-enemy status")
	else:
		_expect(false, "multi enemy battle restores per-enemy status")
	restored_director.delete_saved_run(slot_id)

	state = RunState.new()
	director = RunDirector.new()
	director.setup(state, slot_id, false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 3
	director.debug_start_encounter_template("common_front_pair")
	director._apply_battle_effect({"op": "hp_damage", "amount": 999, "target": "all_enemies"}, "player", "enemy")
	_expect(state.phase == "card_reward", "multi enemy victory opens common card reward")
	_expect(state.battle.is_empty(), "multi enemy victory clears battle state")
	_expect(state.pending_card_choices.size() > 0, "multi enemy victory creates reward choices")

	state = RunState.new()
	director = RunDirector.new()
	director.setup(state, slot_id, false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 3
	director.debug_start_encounter_template("common_front_pair")
	state.hp = 1
	director._handle_defeat("回帰テスト")
	_expect(state.phase != "battle", "multi enemy defeat leaves battle phase")
	_expect(state.battle.is_empty(), "multi enemy defeat clears battle state")
	_expect(state.retire_count == 1, "multi enemy defeat increments retire count")
	_expect(state.hp == state.max_hp, "multi enemy defeat restores HP for next day")
	director.delete_saved_run(slot_id)

func _test_multi_enemy_target_rules() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 3
	director.debug_start_encounter_template("common_full_future_five")
	_expect(state.phase == "battle", "target rule template starts battle")
	var back_card = {"effects": [{"op": "hp_damage", "amount": 1, "target": "target"}]}
	_expect(director.enemy_target_blocked_reason(3, back_card) != "", "direct target cannot hit back row while front row lives")
	var back_reach_card = {"can_target_back_row": true, "effects": [{"op": "hp_damage", "amount": 1, "target": "target"}]}
	_expect(director.enemy_target_blocked_reason(3, back_reach_card) == "", "back-row-capable card can hit back row")

	var before = _enemy_hp_by_index(state)
	director._apply_battle_effect({"op": "hp_damage", "amount": 1, "target": "all_enemies"}, "player", "enemy")
	_expect(_all_indices_changed_by(state, before, [0, 1, 2, 3, 4], 1), "all_enemies damages every living enemy")

	before = _enemy_hp_by_index(state)
	director._apply_battle_effect({"op": "hp_damage", "amount": 1, "target": "front_enemy"}, "player", "enemy")
	_expect(_all_indices_changed_by(state, before, [0, 1, 2], 1), "front_enemy damages front row")
	_expect(_all_indices_changed_by(state, before, [3, 4], 0), "front_enemy does not damage back row")

	director.select_enemy_target(2)
	before = _enemy_hp_by_index(state)
	director._apply_battle_effect({"op": "hp_damage", "amount": 1, "target": "same_row"}, "player", "enemy")
	_expect(_all_indices_changed_by(state, before, [0, 1, 2], 1), "same_row damages selected row")
	_expect(_all_indices_changed_by(state, before, [3, 4], 0), "same_row does not damage other rows")

	before = _enemy_hp_by_index(state)
	director._apply_battle_effect({"op": "hp_damage", "amount": 1, "target": "back_enemy", "can_target_back_row": true}, "player", "enemy")
	_expect(_all_indices_changed_by(state, before, [3, 4], 1), "back_enemy damages back row")
	_expect(_all_indices_changed_by(state, before, [0, 1, 2], 0), "back_enemy does not damage front row")

	_set_enemy_hp(state, 3, 1)
	before = _enemy_hp_by_index(state)
	director._apply_battle_effect({"op": "hp_damage", "amount": 1, "target": "lowest_hp_enemy"}, "player", "enemy")
	_expect(_all_indices_changed_by(state, before, [3], 1), "lowest_hp_enemy damages only the lowest HP enemy")

	var highest_attack_index = director._enemy_index_highest_attack(director._living_enemy_indices())
	before = _enemy_hp_by_index(state)
	director._apply_battle_effect({"op": "hp_damage", "amount": 1, "target": "highest_attack_enemy"}, "player", "enemy")
	_expect(_all_indices_changed_by(state, before, [highest_attack_index], 1), "highest_attack_enemy damages only the highest attack enemy")

	state = RunState.new()
	director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 3
	director.debug_start_encounter_template("common_full_future_five")
	director._apply_battle_effect({"op": "hp_damage", "amount": 999, "target": "front_enemy"}, "player", "enemy")
	_expect(director._living_enemy_indices_in_row("back").is_empty(), "back row advances when every front enemy is defeated")
	_expect(director._living_enemy_indices_in_row("front").size() == 2, "both surviving back enemies become front row")
	var promoted_enemies = _ensure_array(state.battle.get("enemies", []))
	_expect(int(_ensure_dict(promoted_enemies[3]).get("slot_index", -1)) == 0, "first promoted enemy takes left front slot")
	_expect(int(_ensure_dict(promoted_enemies[4]).get("slot_index", -1)) == 2, "second promoted enemy takes right front slot")

func _test_enemy_pattern_advances_after_turn() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 6
	director._start_battle("boss", _ensure_dict(director.data.bosses_by_id.get("boss5_keyring_shadow", {})))
	_expect(director._current_enemy_action_id() == "b5_probe", "boss5 starts on first pattern action")
	director._execute_enemy_turn()
	_expect(director._current_enemy_action_id() == "b5_creak", "enemy pattern advances after enemy turn")

func _test_enemy_special_behaviors() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 6
	director._start_battle("boss", _ensure_dict(director.data.bosses_by_id.get("boss6_mirror_room", {})))
	director._handle_player_card_specials({"type": "attack", "effects": [{"op": "hp_damage", "amount": 6}]})
	_expect(director._status_value("enemy", "reflect") == 1, "reflect_charge gains charge from attack cards")
	_expect(director._reflect_release_damage({"release_every": 2, "dmg_per_charge": 2, "dmg_cap": 22}) == 2, "reflect_charge releases configured damage")
	_expect(director._status_value("enemy", "reflect") == 0, "reflect release consumes charge")

	state = RunState.new()
	director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 6
	director._start_battle("boss", _ensure_dict(director.data.bosses_by_id.get("boss5_keyring_shadow", {})))
	state.battle["turn"] = 3
	state.battle["hand"] = [{"id": "a"}, {"id": "b"}]
	director._apply_card_locking_turn_start()
	var locked_count = 0
	for card_variant in _ensure_array(state.battle.get("hand", [])):
		locked_count += 1 if bool(_ensure_dict(card_variant).get("locked", false)) else 0
	_expect(locked_count == 1, "card_locking locks configured hand count")
	state.battle["player_block"] = 10
	director._try_unlock_locked_cards_from_block()
	_expect(director._unlock_locked_cards(9) == 0, "card_locking unlocks after block threshold")

	state = RunState.new()
	director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 4
	director._start_battle("boss", _ensure_dict(director.data.bosses_by_id.get("boss4_endless_corridor", {})))
	_expect(director._apply_enemy_damage_reduction(20) == 18, "corridor_loop applies damage reduction")
	state.battle["turn_player_damage"] = 15
	director._update_corridor_loop_after_turn()
	_expect(not bool(state.battle.get("corridor_loop_active", true)), "corridor_loop ends after required turn damage")

	state = RunState.new()
	director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 2
	director._start_battle("boss", _ensure_dict(director.data.bosses_by_id.get("boss1_alley_shadow", {})))
	state.battle["played_this_turn"] = 5
	director._handle_player_end_turn_specials()
	_expect(director._status_value("enemy", "pursuit") == 1, "pursuit special triggers after many cards")

	state = RunState.new()
	director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 4
	director._start_battle("boss", _ensure_dict(director.data.bosses_by_id.get("boss3_sand_classroom", {})))
	var deck_before = state.deck.size()
	state.battle["special_cycle_turns"] = 2
	state.battle["player_damage_history"] = [0]
	state.battle["turn_player_damage"] = 0
	director._handle_enemy_turn_end_specials()
	_expect(state.deck.size() == deck_before + 1, "task_deadline adds curse when damage window fails")

	state = RunState.new()
	director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 7
	director._start_battle("final", _ensure_dict(director.data.bosses_by_id.get("boss7_fiction_world", {})))
	director._add_status("enemy", "weak", 2)
	state.battle["enemy_block"] = 0
	director._handle_player_turn_start_specials()
	_expect(director._status_value("enemy", "weak") == 0, "fiction_cleanse removes enemy debuffs")
	_expect(int(state.battle.get("enemy_block", 0)) >= 4, "fiction_cleanse adds phase block")

func _test_offense_and_defense_buffs() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	director.debug_start_encounter_template("common_single_pressure")

	var starting_ids = _ensure_array(director.data.run_config.get("starting_deck", []))
	_expect(starting_ids.size() == 12, "starting deck keeps twelve cards")
	_expect(starting_ids.has("atk_line_cut"), "starting deck teaches row targeting")
	_expect(starting_ids.has("atk_heavy_strike"), "starting deck teaches vulnerable")
	_expect(starting_ids.has("skl_meditation"), "starting deck teaches buffs")

	director._add_buff("player", "offense", 0, {"amount": 2})
	director._add_buff("player", "offense", 0, {"amount": 1})
	_expect(director._buff_amount("player", "offense") == 3, "offense applications stack additively")
	var player_buffs = director._buff_map("player")
	player_buffs.erase("offense")
	director._set_buff_map("player", player_buffs)
	director._add_buff("player", "offense", 0, {"amount": 2})
	state.battle["enemy_block"] = 0
	var hp_before = int(state.battle.get("enemy_hp", 0))
	director._apply_battle_effect(
		{"op": "hp_damage", "amount": 3, "times": 2, "target": "target"},
		"player",
		"enemy",
		{"type": "attack"}
	)
	_expect(hp_before - int(state.battle.get("enemy_hp", 0)) == 10, "offense applies to every attack hit")

	state.battle["player_block"] = 0
	director._add_buff("player", "defense", 0, {"amount": 2})
	director._apply_battle_effect(
		{"op": "block_add", "amount": 4, "target": "actor"},
		"player",
		"enemy",
		{"type": "skill"}
	)
	_expect(int(state.battle.get("player_block", 0)) == 6, "defense applies to each block gain")

	director._tick_decaying_buffs("player")
	_expect(director._buff_amount("player", "offense") == 1, "offense decreases by one at turn end")
	_expect(director._buff_amount("player", "defense") == 1, "defense decreases by one at turn end")
	director._tick_decaying_buffs("player")
	_expect(director._buff_amount("player", "offense") == 0, "offense expires at zero")
	_expect(director._buff_amount("player", "defense") == 0, "defense expires at zero")

	state.battle["player_block"] = 0
	var meditation = director.data.get_card("skl_meditation")
	director._apply_battle_effects(_ensure_array(meditation.get("effects", [])), "player", "enemy", meditation)
	_expect(int(state.battle.get("player_block", 0)) == 3, "meditation gains block before defense")
	_expect(director._buff_amount("player", "defense") == 2, "meditation grants defense")

	for card_id in ["skl_ready_stance", "atk_rising_combo", "atk_press_advantage", "skl_brace", "skl_double_barrier", "atk_unyielding_step"]:
		_expect(not director.data.get_card(card_id).is_empty(), "stance card exists: %s" % card_id)

	player_buffs = {}
	director._set_buff_map("player", player_buffs)
	state.battle["enemy_block"] = 0
	hp_before = int(state.battle.get("enemy_hp", 0))
	var press_advantage = director.data.get_card("atk_press_advantage")
	director._apply_battle_effects(_ensure_array(press_advantage.get("effects", [])), "player", "enemy", press_advantage)
	_expect(hp_before - int(state.battle.get("enemy_hp", 0)) == 7, "press advantage attacks before granting offense")
	_expect(director._buff_amount("player", "offense") == 2, "press advantage grants offense after attacking")

	player_buffs = {}
	director._set_buff_map("player", player_buffs)
	state.battle["player_block"] = 0
	var brace = director.data.get_card("skl_brace")
	director._apply_battle_effects(_ensure_array(brace.get("effects", [])), "player", "enemy", brace)
	_expect(int(state.battle.get("player_block", 0)) == 6, "brace grants defense before gaining block")

	state.battle["player_block"] = 0
	var double_barrier = director.data.get_card("skl_double_barrier")
	director._apply_battle_effects(_ensure_array(double_barrier.get("effects", [])), "player", "enemy", double_barrier)
	_expect(int(state.battle.get("player_block", 0)) == 14, "double barrier receives defense on both block gains")

func _test_relic_combat_passives() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.relics = ["elite_iron_shoes"]
	director.debug_start_encounter_template("common_single_pressure")
	_expect(int(state.battle.get("player_block", 0)) >= 3, "battle_start_block_add applies at battle start")

	state.relics.append("elite_bloodcrystal_necklace")
	var hp_before = int(state.battle.get("enemy_hp", 0))
	director._apply_battle_effect({"op": "hp_damage", "amount": 6, "target": "target"}, "player", "enemy", {"type": "attack"})
	_expect(hp_before - int(state.battle.get("enemy_hp", 0)) == 8, "attack_damage_add increases attack card damage")

	state.relics.append("boss3_moon_amulet")
	var block_before = int(state.battle.get("player_block", 0))
	director._apply_battle_effect({"op": "block_add", "amount": 5, "target": "actor"}, "player", "enemy", {"type": "skill"})
	_expect(int(state.battle.get("player_block", 0)) - block_before == 7, "block_card_block_add increases skill block")

	state.relics.append("boss6_magic_quill")
	state.hp = state.max_hp - 5
	state.battle["hand"] = [{"id": "test_skill", "name": "test", "type": "skill", "cost": 0, "effects": []}]
	director.play_battle_card(0)
	_expect(state.hp == state.max_hp - 3, "skill_play_heal_add heals after skill card")

	state.relics.append("elite_soul_devouring_mask")
	state.hp = state.max_hp - 5
	var mp_before = state.mp
	director._apply_relic_battle_end_effects()
	_expect(state.hp == state.max_hp - 3 and state.mp == mp_before + 1, "battle end relic applies HP and MP gains")

	state.relics.append("elite_unbroken_chain")
	state.battle["first_hit_reduction_used"] = false
	var reduced = director._apply_player_damage_modifiers(10)
	var second = director._apply_player_damage_modifiers(10)
	_expect(reduced < 10 and second == 10, "first_hit_damage_reduction applies once per battle")

func _test_reward_and_final_phase_transitions() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 3
	director._start_battle("elite", _ensure_dict(director.data.elite_enemies[0]))
	director._apply_battle_effect({"op": "hp_damage", "amount": 999, "target": "all_enemies"}, "player", "enemy")
	_expect(state.phase == "relic_reward", "elite victory opens relic reward")
	if not state.pending_relic_choices.is_empty():
		director.choose_relic_reward(0)
	_expect(state.phase == "card_reward", "elite relic reward continues to card reward")
	director.skip_card_reward()
	_expect(state.phase != "card_reward" and state.phase != "relic_reward", "elite card reward skip leaves reward phases")

	state = RunState.new()
	director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 3
	state.relics = []
	for relic_variant in director.data.relics:
		var relic = _ensure_dict(relic_variant)
		if director.data._relic_matches_source(relic, "elite") and ["common", "uncommon", "rare"].has(str(relic.get("rarity", ""))):
			state.relics.append(str(relic.get("id", "")))
	director._open_relic_reward("night_map", false, 3, "elite", ["common", "uncommon", "rare"])
	_expect(state.phase == "night_map", "empty relic pool closes reward phase")

	state = RunState.new()
	director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 7
	state.final_route_locked = "true"
	state.final_route_id = "true"
	director._start_battle("final", _ensure_dict(director.data.bosses_by_id.get("boss7_true_core", {})))
	director._apply_battle_effect({"op": "hp_damage", "amount": 9999, "target": "all_enemies"}, "player", "enemy")
	_expect(state.phase == "ended" and state.ending_id == "ed_true_clear", "true final victory ends with true clear")

	state = RunState.new()
	director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 7
	state.final_route_locked = "true"
	state.final_route_id = "true"
	director._start_battle("final", _ensure_dict(director.data.bosses_by_id.get("boss7_true_core", {})))
	state.hp = 0
	director._handle_defeat("final regression")
	_expect(state.phase == "ended" and state.ending_id == "ed_true_fail", "true final defeat ends with true fail")

func _test_sedate_is_consumed_next_turn() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	director.debug_start_encounter_template("common_single_pressure")
	state.battle["player_statuses"] = {"sedate": 3}
	state.battle["draw_pile"] = []
	state.battle["discard_pile"] = []
	director._tick_statuses("player")
	_expect(director._status_value("player", "sedate") == 3, "sedate does not decay before next-turn energy calculation")
	director._begin_player_turn(false)
	_expect(int(state.battle.get("energy", -1)) == maxi(0, state.energy - 3), "all sedate stacks reduce next-turn energy once")
	_expect(director._status_value("player", "sedate") == 0, "sedate clears after next-turn energy penalty")

func _test_power_card_lifecycle_and_save() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	director.debug_start_encounter_template("common_single_pressure")
	state.battle["hand"] = [director.data.get_card("pwr_first_motion")]
	state.battle["energy"] = 3
	director.play_battle_card(0)
	_expect(_ensure_array(state.battle.get("active_powers", [])).size() == 1, "power enters active area")
	_expect(_ensure_array(state.battle.get("discard_pile", [])).is_empty(), "power does not enter discard pile")
	_expect(_ensure_array(state.battle.get("exhaust_pile", [])).size() == 1, "played power enters exhaust pile for the battle")
	var restored = RunState.new()
	restored.from_dict(state.to_dict())
	_expect(_ensure_array(restored.battle.get("active_powers", [])).size() == 1, "active power survives save roundtrip")
	var hp_before = int(state.battle.get("enemy_hp", 0))
	state.battle["attacks_played_this_turn"] = 1
	director._apply_battle_effect({"op":"hp_damage", "amount":1, "target":"target"}, "player", "enemy", {"type":"attack"})
	_expect(hp_before - int(state.battle.get("enemy_hp", 0)) == 4, "first attack power adds damage")

func _test_power_enemy_and_relic_reactions() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(1), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.relics = ["shop_old_photo", "elite_shadow_cup"]
	director.debug_start_encounter_template("common_power_pressure_four")
	state.battle["hand"] = [director.data.get_card("pwr_first_motion")]
	state.battle["draw_pile"] = [director.data.get_card("atk_strike")]
	state.battle["energy"] = 3
	director.play_battle_card(0)
	var chart = _ensure_dict(_ensure_array(state.battle.get("enemies", []))[2])
	_expect(int(chart.get("block", 0)) == 5, "power-reactive enemy gains block")
	_expect(int(_ensure_dict(chart.get("statuses", {})).get("pursuit", 0)) == 1, "power-reactive enemy gains pursuit")
	_expect(int(state.battle.get("player_block", 0)) >= 4, "power relic grants block")
	_expect(_ensure_array(state.battle.get("hand", [])).size() == 1, "first-power relic draws a card")

func _array_count(items, value: String) -> int:
	if typeof(items) != TYPE_ARRAY:
		return 0
	var count = 0
	for item in items:
		if str(item) == value:
			count += 1
	return count

func _deck_has_card(deck, card_id: String) -> bool:
	for card_variant in _ensure_array(deck):
		if str(_ensure_dict(card_variant).get("id", "")) == card_id:
			return true
	return false

func _enemy_hp_by_index(state: RunState) -> Dictionary:
	var result = {}
	var enemies = _ensure_array(state.battle.get("enemies", []))
	for i in range(enemies.size()):
		result[i] = int(_ensure_dict(enemies[i]).get("hp", 0))
	return result

func _set_enemy_hp(state: RunState, index: int, hp: int) -> void:
	var enemies = _ensure_array(state.battle.get("enemies", []))
	if index < 0 or index >= enemies.size():
		return
	var enemy = _ensure_dict(enemies[index]).duplicate(true)
	enemy["hp"] = hp
	enemy["alive"] = hp > 0
	enemies[index] = enemy
	state.battle["enemies"] = enemies

func _all_indices_changed_by(state: RunState, before: Dictionary, indices: Array, amount: int) -> bool:
	var enemies = _ensure_array(state.battle.get("enemies", []))
	for index_variant in indices:
		var index = int(index_variant)
		if index < 0 or index >= enemies.size():
			return false
		var hp_before = int(before.get(index, 0))
		var hp_after = int(_ensure_dict(enemies[index]).get("hp", 0))
		if hp_before - hp_after != amount:
			return false
	return true

func _log_contains(items, text: String) -> bool:
	if typeof(items) != TYPE_ARRAY:
		return false
	for item in items:
		if str(item).contains(text):
			return true
	return false

func _text_has_any(text: String, needles: Array) -> bool:
	for needle_variant in needles:
		if text.contains(str(needle_variant)):
			return true
	return false

func _slot_has_temp_files(slot_id: int) -> bool:
	var dir = DirAccess.open("user://saves")
	if dir == null:
		return false
	var prefix = "slot_%d.json." % slot_id
	var legacy_temp_name = "slot_%d.json.tmp" % slot_id
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if file_name == legacy_temp_name or (file_name.begins_with(prefix) and file_name.ends_with(".tmp")):
			dir.list_dir_end()
			return true
		file_name = dir.get_next()
	dir.list_dir_end()
	return false

func _slot(offset: int) -> int:
	var base = int(OS.get_environment("COGAME_SPEC_SLOT_BASE")) if OS.has_environment("COGAME_SPEC_SLOT_BASE") else 80
	return base + offset

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
