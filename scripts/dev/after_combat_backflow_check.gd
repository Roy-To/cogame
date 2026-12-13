extends SceneTree

const Director = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")
const Forecast = preload("res://scripts/core/turn_forecast.gd")
const SLOT = 86

var game = Director.new()
var state = State.new()
var failures = []

func _init() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Backflow save checks require an isolated test home")
		quit(1)
		return
	game.setup(state, SLOT, false)
	for start in [81, 82, 94]:
		_victory(start)
	_escape_and_reload()
	_defeat()
	_separate_queues()
	_terminal()
	game.delete_saved_run(SLOT)
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("AFTER_COMBAT_BACKFLOW_OK")
	quit(0 if failures.is_empty() else 1)

func _battle(kind: String = "common", hp: int = 100) -> void:
	var enemy = game.data.get_enemy("enm_small_shadow")
	game._start_battle_with_enemies(kind, [game._make_enemy_state(enemy, hp, 0, "front", "center")])

func _start(start: int, kind: String = "common", hp: int = 100) -> void:
	game.rng.seed = 419
	game.loop_index = 2
	state.reset(game.data.run_config, game.data.starting_deck(), 2, {}, false)
	state.day = 3
	state.mp = 70
	_battle(kind, hp)
	state.st = start
	state.battle.energy = 3
	state.battle.hand = [game.data.get_card("mem_closed_door")]

func _check(st: int, total: int, pending: int, resolved: int, context: String) -> void:
	var actual = [state.st, state.backflow_total_count, state.pending_backflow_count, state.backflow_trigger_serial]
	_expect(actual == [st, total, pending, resolved], "%s expected %s, got %s" % [context, [st, total, pending, resolved], actual])

func _victory(start: int) -> void:
	_start(start, "common", 10)
	var before = state.to_dict()
	var rng = game.rng.state
	var prediction = Forecast.predict_card(game, 0)
	var rolls = 1 if start >= 82 else 0
	var remainder = (start + 18) % 100
	_expect(prediction.victory and prediction.rolls == 0 and not prediction.immediate_uncertain, "The current battle must not roll the aftermath")
	_expect(prediction.after_combat.rolls == rolls and prediction.after_combat.st_after == remainder, "Threshold forecast at %d" % start)
	_expect(prediction.after_combat.get("reserved", -1) == rolls, "Reservation forecast at %d" % start)
	_expect(before == state.to_dict() and game.rng.state == rng, "Forecast changed state or RNG")
	game.play_battle_card(0)
	_expect(state.phase == "card_reward" and state.battle.is_empty(), "Expected a real victory")
	_check(remainder, rolls, rolls, 0, "victory at %d" % start)
	if start == 82:
		_roundtrip("reward before a reserved roll")
		_check(0, 1, 1, 0, "restored reward")
		_battle()
		_check(0, 1, 0, 1, "first battle after restored reward")

func _roundtrip(context: String) -> void:
	var rng = game.rng.state
	var phase = state.phase
	_expect(game.save_run(), "Could not save " + context)
	var restored = State.new()
	var loaded = Director.new()
	loaded.setup(restored, SLOT, false)
	_expect(loaded._load_saved_run() and restored.phase == phase and loaded.rng.state == rng, "Could not restore " + context)
	game = loaded
	state = restored

func _escape_and_reload() -> void:
	_start(90)
	for i in range(5):
		game.battle_specials.queue_card_after_combat_effects(game.data.get_card("mem_pressing_hand"))
	game.escape_battle()
	_expect(state.phase == "battle", "An early escape must remain blocked")
	_check(90, 0, 0, 0, "blocked escape")
	_roundtrip("during battle")
	state.battle.turn = 4
	game.escape_battle()
	_expect(state.day == 4 and state.mp == 65, "The five queued costs must apply once on escape")
	_check(10, 2, 2, 0, "escape across two thresholds")
	# A subsequent daytime reservation shares the same queue.
	game._apply_effects([{"op": "queue_backflow_roll"}])
	_roundtrip("between battles")
	_check(10, 3, 3, 0, "escape plus day event")
	game.data.backflow_events.day_weights["3"] = {"weak": 100}
	game.data.backflow_events.day_weights["4"] = {"vulnerable": 100}
	_battle()
	_check(10, 3, 0, 3, "next battle")
	_expect(state.battle.player_statuses.get("vulnerable", 0) == 6 and not state.battle.player_statuses.has("weak"), "Use the next battle's table")
	_roundtrip("after resolution")
	_check(10, 3, 0, 3, "restored battle")
	_expect(state.battle.player_statuses.get("vulnerable", 0) == 6, "Loading repeated or erased the effect")
	game.debug_win_battle()
	_battle()
	_check(10, 3, 0, 3, "later battle")
	_expect(not state.battle.player_statuses.has("vulnerable"), "Reservation repeated")

func _defeat() -> void:
	_start(82)
	game.play_battle_card(0)
	_check(82, 0, 0, 0, "nonlethal memory card")
	game._handle_defeat("test")
	_expect(state.day == 4 and state.retire_count == 1 and state.mp < 70, "Defeat penalties missing")
	_check(0, 1, 1, 0, "defeat")
	_battle()
	_check(0, 1, 0, 1, "battle after defeat")

func _separate_queues() -> void:
	_start(95)
	game._apply_effects([{"op": "st_add", "amount": 5}])
	_check(0, 1, 0, 0, "in-battle threshold")
	_expect(state.battle.pending_backflow_count == 1, "Active combat must retain its own roll")
	var rng = game.rng.state
	state.battle.after_combat_effects = [
		{"op": "pressure_add", "amount": 17}, {"op": "queue_backflow_roll"}
	]
	state.battle.energy = 0
	var cost = Forecast.predict(game).after_combat
	_expect(cost.st_gain == 102 and cost.st_after == 2 and cost.reserved == 2, "A direct reservation does not consume 100 pressure: %s" % cost)
	game.battle_specials.apply_after_combat_effects(state.battle)
	_check(2, 3, 2, 0, "mixed queues")
	_expect(state.battle.pending_backflow_count == 1 and game.rng.state == rng, "Aftermath moved an unrelated roll or sampled RNG")
	game._flush_battle_backflows()
	_check(2, 3, 2, 1, "active roll flushed")

func _terminal() -> void:
	for victory in [true, false]:
		_start(82, "final", 10 if victory else 100)
		state.day = 7
		state.final_route_locked = "true"
		if victory:
			var prediction = Forecast.predict_card(game, 0)
			_expect(prediction.after_combat.rolls == 1 and prediction.after_combat.get("reserved", -1) == 0, "Final threshold must not promise another battle")
		game.play_battle_card(0)
		if not victory:
			game._handle_defeat("test")
		_expect(state.phase == "ended" and state.ending_id == ("ed_true_clear" if victory else "ed_true_fail"), "Final outcome changed")
		_check(0, 1, 0, 0, "terminal battle")
		_expect(game._load_saved_run(), "Ending autosave missing")
		_check(0, 1, 0, 0, "terminal save")
		game.begin_new_run(false)
		_check(0, 0, 0, 0, "new loop")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
