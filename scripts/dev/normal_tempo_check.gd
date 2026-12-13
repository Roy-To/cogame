extends SceneTree

const Director = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")

var director = Director.new()
var state = State.new()
var failed = false

func _init() -> void:
	director.setup(state, 93, false)
	_check_boss("normal", false, 2, "boss_day2_nurse_solo", "boss2_night_nurse", 81)
	_check_boss("normal", false, 2, "boss_day2_alley_formation", "boss1_alley_shadow", 81)
	_check_boss("normal", false, 4, "boss_day4_corridor_formation", "boss4_endless_corridor", 85)
	_check_boss("hard", false, 2, "boss_day2_nurse_solo", "boss2_night_nurse", 100)
	_check_boss("normal", true, 2, "boss_day2_nurse_solo", "boss2_night_nurse", 82)
	if not failed:
		print("NORMAL_TEMPO_OK")
	quit(1 if failed else 0)

func _check_boss(mode: String, tutorial: bool, day: int, template: String, leader_id: String, expected_hp: int) -> void:
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {}, tutorial, mode)
	state.day = day
	# Fix the leader's base HP so authored enemy stats can evolve independently.
	var overrides = {leader_id: {"id": leader_id, "max_hp": 100}}
	var enemies = director.encounter_builder.build_battle_enemies_from_template("boss", template, overrides)
	for enemy in enemies:
		if enemy["data"]["id"] != leader_id:
			continue
		if enemy["hp"] == expected_hp and enemy["max_hp"] == expected_hp:
			return
		push_error("%s %s tutorial=%s expected HP %d, got %d" % [mode, template, tutorial, expected_hp, enemy["hp"]])
		failed = true
		return
	push_error("Missing leader %s in %s" % [leader_id, template])
	failed = true
