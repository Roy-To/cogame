extends SceneTree

const Forecast = preload("res://scripts/core/turn_forecast.gd")
const Director = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")
var game = Director.new()
var state = State.new()
var failures = []

func _init() -> void:
	game.setup(state, 88, false)
	_expect(_cases(), "Targeted card forecast checks did not finish")
	_expect(_statuses(), "Enemy status checks did not finish")
	_expect(_hidden_draws(), "Hidden draw checks did not finish")
	_expect(_aftermath(), "After-combat checks did not finish")
	_expect(_catalog(false), "Card catalog comparison did not finish")
	_expect(_catalog(true), "Upgraded catalog comparison did not finish")
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("CARD_FORECAST_OK")
	quit(0 if failures.is_empty() else 1)

func _battle(id: String) -> void:
	game.rng.seed = 42
	state.reset(game.data.run_config, game.data.starting_deck(), 2, {}, false, "normal")
	state.day = 3
	var enemy = {"id": "dummy", "name": "影", "pattern": ["act"], "actions": {"act": {"effects": [{"op": "hp_damage", "amount": 6}]}}}
	game._start_battle_with_enemies("common", [
		game._make_enemy_state(enemy, 50, 0, "front", "left"),
		game._make_enemy_state(enemy, 50, 1, "front", "right")
	])
	state.hp = 50
	state.st = 10
	state.battle.enemy_attack_multiplier = 1.0
	state.battle.player_block = 2
	state.battle.energy = 3
	state.battle.hand = [game.data.get_card(id)]
	state.battle.draw_pile = []
	for i in range(10):
		state.battle.draw_pile.append(game.data.get_card("atk_strike"))
	state.battle.discard_pile = []
	state.battle.enemies[1].block = 4
	game.select_enemy_target(0)

func _preview(index: int = 0, target: int = -1) -> Dictionary:
	var before = state.to_dict()
	var rng = game.rng.state
	var result = Forecast.predict_card(game, index, target)
	_expect(result == Forecast.predict_card(game, index, target), "Repeated preview changed")
	_expect(state.to_dict() == before and game.rng.state == rng, "Preview changed combat, selection or RNG")
	return result

func _cases() -> bool:
	_expect(_preview().is_empty(), "Preview outside combat")
	_battle("atk_double_tap")
	_expect(_preview(-1).is_empty() and _preview(1).is_empty(), "Invalid hand position")
	_expect(_preview().damage == 6 and _preview(0, 1).damage == 2, "Multi-hit damage must use the requested target's block")
	var original_hp = state.battle.enemies[1].hp
	var hits = _preview(0, 1).enemies
	_expect(hits == [{"hp": original_hp, "block": 0, "statuses": {}}, {"hp": original_hp - 2, "block": 0, "statuses": {}}], "Predict remaining HP and consumed Block per enemy")
	state.battle.enemies[1].block = 10
	_expect(_preview(0, 1).enemies[1] == {"hp": original_hp, "block": 4, "statuses": {}}, "Show full absorption without HP loss")
	_expect(_preview(0, 99).has("reason"), "Invalid target must not fall back to the selected enemy")
	state.battle.enemies[1].row = "back"
	_expect(_preview(0, 1).has("reason"), "Attack cannot reach protected back row")
	state.battle.hand[0].locked = true
	_expect(_preview().has("reason"), "Locked card")
	state.battle.hand[0].locked = false
	state.battle.energy = 0
	_expect(_preview().has("reason"), "Insufficient EN")

	_battle("atk_scratch_all")
	state.battle.enemies[1].hp = 1
	var result = _preview()
	_expect(result.damage == 8 and not result.victory and result.ending.attack == 6, "Overkill and defeated enemy attack")
	state.battle.enemies[0].hp = 2
	game._sync_enemy_mirror_from_current()
	result = _preview()
	_expect(result.damage == 3 and result.victory and result.ending.is_empty(), "Victory must stop before a turn or reward")

	_expect(result.enemies[0].hp == 0 and result.enemies[1].hp == 0, "All enemies defeated")
	_battle("atk_scratch_all")
	state.battle.enemies[0].hp = 2
	state.battle.enemies[1].row = "back"
	state.battle.enemies[1].slot_index = 3
	game._sync_enemy_mirror_from_current()
	result = _preview()
	_expect(result.enemies[0].hp == 0 and result.enemies[1].hp == state.battle.enemies[1].hp - 3, "Back row promotion must preserve original enemy identity")
	_battle("def_defend")
	state.st = 93
	_expect(Forecast.predict(game).rolls == 1, "Expected backflow without card")
	result = _preview()
	_expect(result.block == 5 and result.energy == 2 and result.ending.st_after == 99 and not result.uncertain, "Guard should avert backflow")
	state.battle.hand[0].effects.append({"op": "st_add", "amount": 105})
	result = _preview()
	_expect(result.st == 98 and result.rolls == 1 and result.ending.rolls == 2 and result.ending.st_after == 4 and result.uncertain, "Both card and end-turn rolls must count")
	_battle("def_defend")
	state.battle.hand[0].effects.append({"op": "hp_damage", "amount": 100, "target": "actor"})
	result = _preview()
	_expect(result.hp == 0 and not result.victory and result.ending.is_empty(), "Self-damage must stop before defeat progression")
	_battle("atk_three_slices")
	result = _preview()
	_expect(result.immediate_uncertain and result.uncertain and result.ending.uncertain, "Random target must mark the projection as an estimate")
	return true

func _statuses() -> bool:
	_battle("skl_lower_voice")
	state.battle.enemies[1].statuses = {"weak": 1}
	var result = _preview(0, 1)
	_expect(result.enemies[1].get("statuses") == {"weak": 3}, "Show status-only effects before the enemy turn ticks")
	game.select_enemy_target(1)
	game.play_battle_card(0)
	_expect(state.battle.enemies[1].statuses == result.enemies[1].get("statuses"), "Status-only prediction differed from play")

	_battle("skl_all_breathe")
	state.battle.active_powers = [game.data.get_card("pwr_record_wound")]
	result = _preview()
	_expect(result.enemies[0].get("statuses") == {"weak": 1, "vulnerable": 2}, "Power extends first application only")
	_expect(result.enemies[1].get("statuses") == {"weak": 1, "vulnerable": 1}, "Second enemy must not receive the power bonus")
	game.play_battle_card(0)
	for i in range(2):
		_expect(state.battle.enemies[i].statuses == result.enemies[i].get("statuses"), "Group effect mismatch")

	for id in ["atk_heavy_strike", "atk_alarm_spike", "mem_mirror_shard"]:
		_battle(id)
		if id != "atk_heavy_strike":
			state.battle.hand[0] = game.data.upgrade_card(state.battle.hand[0])
		state.battle.enemies[0].hp = 1
		state.battle.enemies[1].data.name = "二体目"
		state.battle.enemies[1].row = "back"
		state.battle.enemies[1].slot_index = 3
		game._sync_enemy_mirror_from_current()
		result = _preview()
		var expected = {"weak": 2} if id == "atk_alarm_spike" else {"vulnerable": 1}
		_expect(result.enemies[0].hp == 0 and result.enemies[1].get("statuses") == expected, "Missing follow-up on promoted survivor " + id)
		game.play_battle_card(0)
		_expect(state.battle.enemies[1].statuses == expected, "Actual follow-up differs " + id)
		var log_text = "\n".join(state.log)
		var change = "弱体 0→2" if id == "atk_alarm_spike" else "脆弱 0→1"
		_expect(log_text.contains("二体目の" + change), "Log the enemy receiving the follow-up " + id)
		_expect(not log_text.contains("role=") and not log_text.contains("target=") and log_text.contains("使用。対象　前列"), "Card use should describe the selected enemy")
	return true

func _hidden_draws() -> bool:
	for pile in ["draw_pile", "discard_pile"]:
		for curse in ["curse_grit", "curse_blank", "curse_rumin", "curse_choke", "curse_gaze"]:
			_battle("skl_breath")
			state.hp = 8
			state.battle.draw_pile = []
			state.battle[pile] = [game.data.get_card("atk_strike"), game.data.get_card(curse)]
			var first = _preview()
			state.battle[pile].reverse()
			_expect(first == _preview(), "Preview revealed the order of %s in %s" % [curse, pile])
			_expect(first.get("unknown_draw", false) and first.ending.uncertain, "Missing draw warning for %s in %s" % [curse, pile])
			_expect(not Forecast.predict(game).uncertain, "An undrawn card must not affect the turn forecast")
		_battle("skl_shallow_sleep")
		state.hp = 8
		state.battle.draw_pile = []
		state.battle[pile] = [game.data.get_card("curse_grit"), game.data.get_card("atk_strike")]
		var forced = _preview()
		state.battle[pile].reverse()
		_expect(forced == _preview() and not forced.uncertain and forced.ending.lethal, "Cannot miss a forced lethal curse in %s" % pile)
		state.battle[pile].append(game.data.get_card("atk_strike"))
		_expect(_preview().unknown_draw, "A third card makes the two-card draw uncertain")
		state.battle[pile].pop_back()
		state.battle.hand[0] = game.data.get_card("skl_count_cards")
		var discard = _preview()
		state.battle[pile].reverse()
		_expect(discard.uncertain and discard == _preview(), "Random discard after drawing the entire pile leaked its order")
		state.battle.hand[0] = game.data.get_card("skl_shallow_sleep")
		for i in range(9):
			state.battle.hand.append(game.data.get_card("atk_strike"))
		_expect(_preview().unknown_draw, "The hand limit prevents drawing the entire pile")
	_battle("skl_breath")
	state.hp = 8
	state.battle.draw_pile = [game.data.get_card("curse_grit")]
	var only = _preview()
	_expect(not only.uncertain and only.ending.lethal, "A known last card must keep its end-turn effect")
	state.battle.draw_pile = [game.data.get_card("atk_strike"), game.data.get_card("def_defend")]
	_expect(not _preview().uncertain, "Ordinary draws have no effect on the forecast")
	_battle("atk_strike")
	state.battle.draw_pile.append(game.data.get_card("curse_grit"))
	_expect(not _preview().uncertain, "Do not warn if no card will be drawn")
	state.battle.active_powers = [{"power": {"card_cadence": 1, "card_cadence_draw": 1}}]
	_expect(_preview().get("unknown_draw", false), "Indirect power draws must also protect the draw order")
	return true

func _aftermath() -> bool:
	_battle("mem_closed_door")
	state.st = 90
	state.battle.enemies[0].hp = 10
	state.battle.enemies[1].hp = 0
	game._sync_enemy_mirror_from_current()
	var win = _preview()
	_expect(win.victory and win.st == 90 and win.ending.is_empty(), "Winning card must stop at victory")
	_expect(win.get("after_combat") == {"st_gain": 18, "st_after": 8, "rolls": 1, "reserved": 1, "mp_delta": 0}, "Missing winning card pressure at threshold")
	game.play_battle_card(0)
	_expect(state.st == 8 and state.backflow_total_count == 1 and state.pending_backflow_count == 1, "Victory projection should agree with the real reward transition")
	_battle("mem_pressing_hand")
	state.battle.after_combat_effects = game.data.get_card("mem_closed_door").after_combat_effects
	var before = Forecast.predict(game)
	var result = _preview()
	_expect(not result.victory and result.st == state.st, "Deferred costs must not be charged during the turn")
	_expect(before.get("after_combat", {}).get("st_gain") == 18, "Pending pressure should be visible without selecting a card")
	_expect(result.get("after_combat", {}).get("st_gain") == 42 and result.get("after_combat", {}).get("mp_delta") == -1, "Combine prior and new costs including MP")
	game.play_battle_card(0)
	_expect(Forecast.predict(game) == result.ending, "Queued cost changed after selecting a card")
	return true

func _catalog(upgraded: bool) -> bool:
	var compared = 0
	for original in game.data.cards:
		_battle(original.id)
		if upgraded:
			state.battle.hand[0] = game.data.upgrade_card(state.battle.hand[0])
		var card = state.battle.hand[0]
		var result = _preview(0, 1)
		if result.has("reason"):
			_expect(not game.battle_card_unavailable_reason(card).is_empty(), "Unexpected rejection for %s" % card.id)
			continue
		if result.uncertain:
			continue
		var total_hp = state.battle.enemies[0].hp + state.battle.enemies[1].hp
		game.select_enemy_target(1)
		game.play_battle_card(0)
		var damage = total_hp - state.battle.enemies[0].hp - state.battle.enemies[1].hp
		_expect(result.damage == damage and result.block == state.battle.player_block - 2 and result.energy == state.battle.energy, "Card effect mismatch for %s" % card.id)
		for i in range(state.battle.enemies.size()):
			var actual = state.battle.enemies[i]
			_expect(result.enemies[i] == {"hp": actual.hp, "block": actual.block, "statuses": actual.statuses}, "Target %d mismatch for %s" % [i, card.id])
		_expect(result.hp == state.hp and result.st == state.st, "Immediate HP/ST mismatch for %s" % card.id)
		_expect(result.ending == Forecast.predict(game), "End forecast changed after playing %s" % card.id)
		# Draw only neutral cards so the next hand cannot change HP or ST.
		game.end_battle_turn()
		_expect(result.ending.hp_after == state.hp and result.ending.st_after == state.st, "Enemy turn mismatch for %s" % card.id)
		compared += 1
	print("Compared %d deterministic previews across %d cards (upgraded=%s)" % [compared, game.data.cards.size(), upgraded])
	return compared >= 90

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
