extends SceneTree

const TestSaveSlot = preload("res://scripts/dev/test_save_slot.gd")

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")

var failures: Array = []

func _init() -> void:
	if not TestSaveSlot.valid_override("COGAME_AUDIT_GAMEPLAY_SLOT"):
		quit(1)
		return
	_test_content_contracts()
	_test_positive_event_filter()
	_test_relic_trigger_separation()
	_test_small_light_uses_pre_draw_hand_size()
	_test_backflow_curse_count()
	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		quit(1)
		return
	print("Audit gameplay regression checks: ok")
	quit()

func _test_content_contracts() -> void:
	var director = _new_director()
	var fiction_boss = {}
	for boss_variant in director.data.bosses:
		var boss = _dict(boss_variant)
		if str(boss.get("id", "")) == "boss7_fiction_world":
			fiction_boss = boss
			break
	var phase_special = {}
	for phase_variant in _array(fiction_boss.get("phases", [])):
		for special_variant in _array(_dict(phase_variant).get("specials", [])):
			var special = _dict(special_variant)
			if str(special.get("id", "")) == "reflect_charge":
				phase_special = special
	_expect(int(phase_special.get("charge_on_attack", 0)) == 1, "fiction reflect charge must use runtime charge_on_attack key")
	_expect(not phase_special.has("charge_per_player_card"), "obsolete fiction reflect key remains")

	var bell = director.data.get_relic("elite_whisper_bell")
	var bell_passive = _dict(bell.get("passive", {}))
	_expect(int(bell_passive.get("enemy_defeat_mp_add", 0)) == 2, "whisper bell must trigger for every enemy defeat")
	_expect(not bell_passive.has("battle_win_mp_add"), "whisper bell still uses battle-win trigger")

	var count_card = director.data.get_card("skl_count_cards")
	for effect_variant in _array(count_card.get("effects", [])) + _array(_dict(count_card.get("upgrade", {})).get("effects", [])):
		var effect = _dict(effect_variant)
		if str(effect.get("op", "")) == "hand_discard_random":
			_expect(int(effect.get("count", 0)) == 1, "hand_discard_random must use count")
			_expect(not effect.has("amount"), "ignored hand_discard_random amount remains")

	var front_break = director.data.get_card("atk_front_break")
	_expect(str(front_break.get("text", "")).contains("脆弱1"), "front break text must describe vulnerable effect")

	var power_count = 0
	for card_variant in director.data.cards:
		var card = _dict(card_variant)
		if str(card.get("type", "")) != "power":
			continue
		power_count += 1
		var upgrade = _dict(card.get("upgrade", {}))
		_expect(upgrade.has("text"), "power upgrade needs explicit text: %s" % str(card.get("id", "")))
		var upgraded = director.data.upgrade_card(card)
		_expect(not str(upgraded.get("text", "")).ends_with("[強化]"), "power upgrade fell back to generic text: %s" % str(card.get("id", "")))
	_expect(power_count == 15, "expected 15 power cards, got %d" % power_count)
	_expect(str(director.data.upgrade_card(director.data.get_card("pwr_daydream")).get("text", "")).contains("使用時に1枚引く"), "daydream upgrade text must describe activation draw")

func _test_positive_event_filter() -> void:
	var director = _new_director()
	var effects = [
		{"op": "mp_add", "amount": 2},
		{"op": "mp_add", "amount": -1},
		{"op": "hp_heal", "amount": 0},
		{"op": "st_sub", "amount": 10},
		{"op": "card_add", "card_id": "curse_blank", "count": 1},
		{"op": "card_add", "card_id": "mem_keyhole", "count": 1},
		{"op": "card_upgrade", "count": 1}
	]
	var filtered = director._positive_event_effects(effects)
	_expect(filtered.size() == 4, "positive event filter retained a penalty or dropped a reward")
	for effect_variant in filtered:
		var effect = _dict(effect_variant)
		_expect(not (str(effect.get("op", "")) == "mp_add" and int(effect.get("amount", 0)) < 0), "negative MP was duplicated")
		_expect(str(effect.get("card_id", "")) != "curse_blank", "curse reward was duplicated")

func _test_relic_trigger_separation() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	director.data.relics_by_id["audit_trigger_relic"] = {
		"id": "audit_trigger_relic",
		"name": "audit",
		"passive": {"battle_end_mp_add": 3, "battle_win_mp_add": 7}
	}
	state.relics = ["audit_trigger_relic"]
	state.mp = 0
	director._apply_relic_battle_end_effects(false)
	_expect(state.mp == 3, "non-win battle end applied win-only relic effect")
	director._apply_relic_battle_end_effects(true)
	_expect(state.mp == 13, "victory did not combine battle-end and win-only relic effects")

	var escape_state = RunState.new()
	var escape_director = RunDirector.new()
	escape_director.setup(escape_state, _slot(), false)
	escape_state.reset(escape_director.data.run_config, escape_director.data.starting_deck(), 2, {})
	escape_director.data.relics_by_id["audit_trigger_relic"] = director.data.relics_by_id["audit_trigger_relic"]
	escape_state.relics = ["audit_trigger_relic"]
	escape_state.day = 5
	escape_state.mp = 0
	escape_director.debug_start_encounter_template("common_single_pressure")
	escape_state.battle["turn"] = 4
	escape_director.escape_battle()
	_expect(escape_state.mp == 3, "escape did not apply battle-end effect exactly once, or applied win-only effect")

	var defeat_state = RunState.new()
	var defeat_director = RunDirector.new()
	defeat_director.setup(defeat_state, _slot(), false)
	defeat_state.reset(defeat_director.data.run_config, defeat_director.data.starting_deck(), 2, {})
	defeat_director.data.relics_by_id["audit_trigger_relic"] = director.data.relics_by_id["audit_trigger_relic"]
	defeat_state.relics = ["audit_trigger_relic"]
	defeat_state.day = 5
	defeat_state.mp = 100
	defeat_director.debug_start_encounter_template("common_single_pressure")
	var expected_after_defeat = 103 - defeat_director._defeat_mp_loss_for_day(defeat_state.day)
	defeat_director._handle_defeat("audit")
	_expect(defeat_state.mp == expected_after_defeat, "defeat did not apply battle-end effect exactly once, or applied win-only effect")

	var victory_state = RunState.new()
	var victory_director = RunDirector.new()
	victory_director.setup(victory_state, _slot(), false)
	victory_state.reset(victory_director.data.run_config, victory_director.data.starting_deck(), 2, {})
	victory_director.data.relics_by_id["audit_trigger_relic"] = director.data.relics_by_id["audit_trigger_relic"]
	victory_state.relics = ["audit_trigger_relic"]
	victory_state.day = 5
	victory_state.mp = 0
	victory_director.debug_start_encounter_template("common_single_pressure")
	victory_director.debug_win_battle()
	_expect(victory_state.mp == 13, "victory did not apply both battle-end and win-only effects exactly once")

	state.relics = ["elite_whisper_bell"]
	state.mp = 0
	state.day = 5
	director.debug_start_encounter_template("common_full_future_five")
	_expect(_array(state.battle.get("enemies", [])).size() >= 2, "multi-enemy fixture unavailable")
	director._handle_enemy_defeated(0)
	_expect(state.mp == 2, "whisper bell did not trigger on an individual enemy defeat")
	_expect(state.phase == "battle", "individual enemy defeat unexpectedly ended fixture battle")

func _test_small_light_uses_pre_draw_hand_size() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 5
	director.debug_start_encounter_template("common_single_pressure")
	state.battle["active_powers"] = [director.data.get_card("pwr_small_light")]
	state.battle["hand"] = []
	state.battle["discard_pile"] = []
	state.battle["draw_pile"] = [_probe_card("a"), _probe_card("b")]
	director._handle_power_turn_start(3)
	_expect(_array(state.battle.get("hand", [])).size() == 1, "small light did not use pre-draw low-hand snapshot")
	state.battle["hand"] = []
	state.battle["draw_pile"] = [_probe_card("c")]
	director._handle_power_turn_start(4)
	_expect(_array(state.battle.get("hand", [])).is_empty(), "small light triggered above its pre-draw threshold")

func _test_backflow_curse_count() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 7
	director.debug_start_encounter_template("common_single_pressure")
	state.battle["discard_pile"] = []
	director.data.backflow_events["day_weights"] = {"7": {"combat_curse": 1}}
	director.data.backflow_events["curse_counts_by_day"] = {"7": [2]}
	director.enqueue_backflow_roll()
	_expect(_array(state.battle.get("discard_pile", [])).size() == 2, "configured backflow curse count was not consumed")

func _new_director():
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	return director

func _probe_card(id: String) -> Dictionary:
	return {"id": "audit_%s" % id, "name": id, "type": "skill", "cost": 0, "effects": []}

func _slot() -> int:
	return int(OS.get_environment("COGAME_AUDIT_GAMEPLAY_SLOT")) if OS.has_environment("COGAME_AUDIT_GAMEPLAY_SLOT") else 76

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
