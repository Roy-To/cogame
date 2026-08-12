extends SceneTree

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")

var failures = []

func _init() -> void:
	_expect(_damage_from_fixed_attack(0) == 20, "fixed 20-damage attack stays 20 without curse_gaze")
	_expect(_damage_from_fixed_attack(1) == 21, "one discarded curse_gaze raises fixed 20-damage attack to 21")
	_expect(_damage_from_fixed_attack(2) == 22, "two discarded curse_gaze cards stack multiplicatively and raise fixed 20-damage attack to 22")
	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		quit(1)
		return
	print("Curse gaze damage checks: ok")
	quit()

func _damage_from_fixed_attack(curse_count: int) -> int:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, 79, false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	director.debug_start_encounter_template("common_single_pressure")
	state.battle["enemy_attack_multiplier"] = 1.0
	state.battle["enemy_statuses"] = {}
	state.battle["player_statuses"] = {}
	state.battle["player_buffs"] = {}
	state.battle["player_block"] = 0
	state.battle["discard_pile"] = []
	var gaze = _curse_by_id(director, "curse_gaze")
	for _i in range(curse_count):
		state.battle["discard_pile"].append(gaze.duplicate(true))
	var hp_before = state.hp
	director._deal_damage("enemy", "player", 20, 1)
	return hp_before - state.hp

func _curse_by_id(director, curse_id: String) -> Dictionary:
	for curse_variant in director.data.curses:
		var curse = _ensure_dict(curse_variant)
		if str(curse.get("id", "")) == curse_id:
			return curse
	_expect(false, "curse not found: %s" % curse_id)
	return {}

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
