extends SceneTree

const Forecast = preload("res://scripts/core/turn_forecast.gd")
const Director = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")
var failures = []
var game = Director.new()
var state = State.new()

func _init() -> void:
	game.setup(state, 88, false)
	_run()
	_compare_encounters()
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("TURN_FORECAST_OK")
	quit(0 if failures.is_empty() else 1)

func _battle(hits: int = 2) -> void:
	game.rng.seed = 420
	state.reset(game.data.run_config, game.data.starting_deck(), 2, {}, false, "normal")
	state.day = 3
	var enemies = []
	for effects in [
		[{"op": "hp_damage", "amount": 6, "times": hits}],
		[{"op": "block_add", "amount": 7, "target": "actor"}, {"op": "hp_damage", "amount": 4}]
	]:
		var enemy = {"id": "dummy", "name": "影", "pattern": ["act"], "actions": {"act": {"effects": effects}}}
		enemies.append(game._make_enemy_state(enemy, 50, enemies.size(), "front", "center"))
	game._start_battle_with_enemies("common", enemies)
	state.hp = 50
	state.st = 10
	state.battle.enemy_attack_multiplier = 1.0
	state.battle.player_block = 5
	state.battle.energy = 3
	state.battle.hand = []
	state.battle.draw_pile = []
	state.battle.discard_pile = []
	state.battle.selected_enemy_index = 1

func _forecast() -> Dictionary:
	var before = state.to_dict()
	var rng = game.rng.state
	var result = Forecast.predict(game)
	_expect(result == Forecast.predict(game), "Forecast is unstable")
	_expect(before == state.to_dict() and rng == game.rng.state, "Forecast altered state, selection, effects or RNG")
	return result

func _run() -> void:
	_expect(_forecast().is_empty(), "Preview outside battle")
	_battle()
	var preview = Forecast.Simulation.new(game)
	_expect(preview.save_manager == null and preview.data == game.data, "Preview must reuse the catalog without opening storage")
	state.battle.pending_enemy_attack_effects = [{"total_damage": 1000}]
	var result = _forecast()
	_expect(result.attack == 16 and result.blocked == 5 and result.hp_after == 39, "Multi-hit block resolution")
	_expect(result.enemy_block == 7 and result.st_gain == 9 and result.st_after == 19, "Enemy guard and unused energy")
	_expect(not result.lethal and not result.uncertain, "Ordinary forecast should be exact")
	_compare_end(result)

	_battle()
	state.battle.active_powers = [game.data.get_card("pwr_hold_breath")]
	state.st = 94
	result = _forecast()
	_expect(result.carried == 1 and result.st_gain == 6 and result.st_after == 0, "Carried EN must not increase pressure")
	_expect(result.rolls == 1 and result.uncertain, "Flag random backflow on the exact threshold")
	state.st = 93
	result = _forecast()
	_expect(result.rolls == 0 and result.st_after == 99 and not result.uncertain, "Wrong near-threshold warning")
	_compare_end(result)

	_battle()
	state.battle.player_statuses = {"vulnerable": 1}
	_expect(_forecast().attack == 16, "One vulnerable stack expires before attacks")
	state.battle.player_statuses = {"vulnerable": 2}
	_expect(_forecast().attack == 24, "Surviving vulnerable stack affects all hits")
	state.run_mode = "hard"
	state.relics = ["elite_unbroken_chain"]
	state.battle.hand = [game.data.get_card("curse_grit")]
	result = _forecast()
	_expect(result.blocked == 3 and result.attack != 24, "Hard, relic and end-of-hand effects")
	_compare_end(result)

	_battle()
	state.hp = 1
	result = _forecast()
	_expect(result.lethal and result.hp_after == 0 and result.attack == 6 and result.enemy_block == 0, "Stop at lethal hit")
	_battle()
	state.battle.hand = [{"end_turn_effects": [{"op": "hp_damage", "target": "all_enemies", "amount": 100}]}]
	result = _forecast()
	_expect(result.attack == 0 and result.hp_after == 50 and game.run_history.is_empty(), "End-of-hand victory must stop before rewards")
	_battle()
	state.battle.hand = [{"end_turn_effects": [{"op": "st_add", "amount": 201}]}]
	result = _forecast()
	_expect(result.rolls == 2 and result.st_gain == 9 and result.st_after == 20 and result.uncertain, "Separate EN pressure from repeated rolls")
	_battle(18)
	state.max_hp = 200
	state.hp = 200
	_expect(_forecast().attack == 112, "Do not truncate long multi-hit actions to the animation queue")
	_battle()
	state.battle.hand = [game.data.get_card("def_defend")]
	var initial = _forecast()
	game.play_battle_card(0)
	result = _forecast()
	_expect(result.hp_after > initial.hp_after and result.st_gain < initial.st_gain, "Guard must refresh both forecasts")
	_compare_end(result)

func _compare_encounters() -> void:
	var turns = 0
	for template in game.data.encounter_templates:
		game.rng.seed = 420
		state.reset(game.data.run_config, game.data.starting_deck(), 2, {}, false, "hard")
		state.day = 7 if template.kind == "final" else 4
		state.max_hp = 500
		state.hp = state.max_hp
		game.debug_start_encounter_template(template.id)
		for turn in range(3):
			if state.phase != "battle":
				failures.append("No active encounter for %s" % template.id)
				break
			# Keep the next draw neutral. The prediction ends before that draw.
			state.battle.draw_pile = []
			for i in range(5):
				state.battle.draw_pile.append(game.data.get_card("atk_strike"))
			state.battle.player_block = 3 * turn
			state.battle.pending_enemy_attack_effects = []
			state.st = 0
			var result = _forecast()
			game.end_battle_turn()
			if result.uncertain:
				continue
			var attack = 0
			var blocked = 0
			for hit in state.battle.pending_enemy_attack_effects:
				attack += hit.total_damage
				blocked += hit.blocked_damage
			_expect(state.hp == result.hp_after and state.st == result.st_after and attack == result.attack and blocked == result.blocked, "Mismatch in %s turn %d" % [template.id, turn + 1])
			turns += 1
	_expect(turns >= game.data.encounter_templates.size(), "Insufficient deterministic coverage")
	print("Compared %d enemy turns across %d encounters" % [turns, game.data.encounter_templates.size()])

func _compare_end(result: Dictionary) -> void:
	game.end_battle_turn()
	_expect(state.hp == result.hp_after and state.st == result.st_after, "Forecast and actual turn differ")

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
