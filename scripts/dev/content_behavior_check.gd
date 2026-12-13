extends SceneTree

const TestSaveSlot = preload("res://scripts/dev/test_save_slot.gd")

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")

var failures = []
var card_runs = 0
var relic_runs = 0

func _init() -> void:
	if not TestSaveSlot.valid_override("COGAME_CONTENT_SLOT"):
		quit(1)
		return
	_test_all_cards()
	_test_all_relics()
	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		quit(1)
		return
	print("Content behavior checks: ok cards=%d relics=%d" % [card_runs, relic_runs])
	quit()

func _test_all_cards() -> void:
	var probe_state = RunState.new()
	var probe_director = RunDirector.new()
	probe_director.setup(probe_state, _slot(), false)
	for card_variant in probe_director.data.cards:
		var card = _ensure_dict(card_variant)
		_test_card_variant(card, false)
		if typeof(card.get("upgrade")) == TYPE_DICTIONARY:
			var upgraded = probe_director.data.upgrade_card(card)
			_expect(bool(upgraded.get("upgraded", false)), "card upgrade flag missing: %s" % str(card.get("id", "")))
			if str(card.get("id", "")) == "atk_heavy_strike":
				_expect(str(upgraded.get("text", "")) == "敵単体に16ダメージ。脆弱1。", "upgraded card description does not reflect effect values: atk_heavy_strike")
			_test_card_variant(upgraded, true)
	for curse_variant in probe_director.data.curses:
		_test_curse_draw(_ensure_dict(curse_variant))

func _test_card_variant(card: Dictionary, upgraded: bool) -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 5
	director.debug_start_encounter_template("common_full_future_five")
	if state.phase != "battle":
		_expect(false, "card test battle did not start: %s" % str(card.get("id", "")))
		return
	state.battle["energy"] = 99
	state.battle["hand"] = [card.duplicate(true)]
	if str(card.get("id", "")) == "skl_shake_off":
		state.battle["player_statuses"] = {"weak": 3, "vulnerable": 3}
	director.select_enemy_target(0)
	var cost = int(card.get("cost", -1))
	director.play_battle_card(0)
	var label = "%s%s" % [str(card.get("id", "")), "+" if upgraded else ""]
	if cost >= 0:
		var played = int(state.battle.get("played_this_turn", 0)) if state.phase == "battle" else 1
		_expect(played == 1, "playable card was not executed: %s" % label)
	else:
		_expect(state.phase == "battle", "unplayable card changed battle phase: %s" % label)
	if str(card.get("id", "")) == "skl_shake_off":
		var expected_remaining = 1 if upgraded else 2
		var player_statuses = _ensure_dict(state.battle.get("player_statuses", {}))
		_expect(int(player_statuses.get("weak", 0)) == expected_remaining, "shake off weak removal mismatch: %s" % label)
		_expect(int(player_statuses.get("vulnerable", 0)) == expected_remaining, "shake off vulnerable removal mismatch: %s" % label)
	card_runs += 1

func _test_curse_draw(card: Dictionary) -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, _slot(), false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	director.debug_start_encounter_template("common_single_pressure")
	state.battle["hand"] = []
	state.battle["draw_pile"] = [card.duplicate(true)]
	state.battle["discard_pile"] = []
	director._draw_cards(1)
	var accounted = _ensure_array(state.battle.get("hand", [])).size() + _ensure_array(state.battle.get("discard_pile", [])).size()
	_expect(accounted == 1, "curse draw did not resolve into hand or discard: %s" % str(card.get("id", "")))
	card_runs += 1

func _test_all_relics() -> void:
	var probe_state = RunState.new()
	var probe_director = RunDirector.new()
	probe_director.setup(probe_state, _slot(), false)
	for relic_variant in probe_director.data.relics:
		var relic = _ensure_dict(relic_variant)
		var relic_id = str(relic.get("id", ""))
		var state = RunState.new()
		var director = RunDirector.new()
		director.setup(state, _slot(), false)
		state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
		var energy_before = state.energy
		var max_hp_before = state.max_hp
		_expect(director._grant_relic(relic_id), "relic could not be granted: %s" % relic_id)
		_expect(state.relics.has(relic_id), "relic missing after grant: %s" % relic_id)
		var expected_energy = _on_gain_amount(relic, "base_energy_add")
		var expected_max_hp = _on_gain_amount(relic, "max_hp_add")
		_expect(state.energy == energy_before + expected_energy, "relic energy on-gain mismatch: %s" % relic_id)
		_expect(state.max_hp == max_hp_before + expected_max_hp, "relic max HP on-gain mismatch: %s" % relic_id)
		state.day = 5
		director.debug_start_encounter_template("common_single_pressure")
		if state.phase == "battle":
			state.battle["energy"] = 99
			state.battle["hand"] = [
				{"id": "probe_attack", "name": "probe", "type": "attack", "cost": 0, "target": "target", "effects": [{"op": "hp_damage", "amount": 1, "target": "target"}]},
				{"id": "probe_skill", "name": "probe", "type": "skill", "cost": 0, "target": "actor", "effects": [{"op": "block_add", "amount": 1, "target": "actor"}]}
			]
			director.play_battle_card(0)
			if state.phase == "battle" and not _ensure_array(state.battle.get("hand", [])).is_empty():
				director.play_battle_card(0)
			if state.phase == "battle":
				director._apply_relic_battle_end_effects()
		relic_runs += 1

func _on_gain_amount(relic: Dictionary, op: String) -> int:
	var total = 0
	for effect_variant in _ensure_array(relic.get("on_gain_effects", [])):
		var effect = _ensure_dict(effect_variant)
		if str(effect.get("op", "")) == op:
			total += int(effect.get("amount", 0))
	return total

func _slot() -> int:
	return int(OS.get_environment("COGAME_CONTENT_SLOT")) if OS.has_environment("COGAME_CONTENT_SLOT") else 78

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
