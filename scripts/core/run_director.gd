extends RefCounted
class_name RunDirector

const DataStoreClass = preload("res://scripts/core/data_store.gd")

var state
var data = DataStoreClass.new()
var rng = RandomNumberGenerator.new()
var persistent_memory_flags = {}
var loop_index = 1

func _init() -> void:
	rng.randomize()

func setup(run_state) -> void:
	state = run_state
	begin_new_run()

func begin_new_run() -> void:
	if state == null:
		return
	if state.phase == "ended":
		loop_index += 1
	state.reset(data.run_config, data.starting_deck(), loop_index, persistent_memory_flags)
	_open_fixed_day_event_if_any()

func perform_day_action(action: String) -> void:
	if state.phase != "day":
		return
	if state.day_actions_left <= 0:
		state.log_event("昼の行動はもう残っていない。")
		return
	if state.day_actions_used.has(action):
		state.log_event("その行動は今日はもう選べない。")
		return
	state.day_actions_used.append(action)
	state.day_actions_left -= 1
	match action:
		"walk":
			_open_random_day_event("walk")
		"nap":
			_perform_nap()
		"chores":
			_open_random_day_event("chores")
		"shop":
			_open_tagged_event_by_id("ev_shop_entry")
		"book":
			_open_tagged_event_by_id("ev_book_select")
		_:
			state.log_event("未定義の昼行動: %s" % action)
			_after_day_resolution()

func resolve_event_choice(index: int) -> void:
	if state.phase != "event":
		return
	var event = state.current_event
	var choices = _ensure_array(event.get("choices", []))
	if index < 0 or index >= choices.size():
		state.log_event("その選択肢は選べない。")
		return
	var choice = choices[index]
	state.log_event("%s: %s" % [str(event.get("title", "イベント")), str(choice.get("label", "選択"))])
	_apply_effects(_ensure_array(choice.get("effects", [])))
	var goto_target = str(choice.get("goto", ""))
	state.current_event = {}
	if goto_target == "__open_shop__":
		state.phase = "shop"
		return
	if state.pending_advance_node:
		var return_phase = state.pending_return_phase
		_clear_pending_phase()
		state.phase = return_phase
		_advance_after_node()
		return
	var next_phase = state.pending_return_phase if state.pending_return_phase != "" else "day"
	_clear_pending_phase()
	state.phase = next_phase
	if next_phase == "day":
		_after_day_resolution()

func resolve_shop(option: String) -> void:
	if state.phase != "shop":
		return
	var shop = _ensure_dict(data.run_config.get("shop", {}))
	match option:
		"buy_common":
			_buy_shop_pack("common", int(shop.get("buy_common_cost_mp", 2)))
		"buy_uncommon":
			_buy_shop_pack("uncommon", int(shop.get("buy_uncommon_cost_mp", 3)))
		"buy_rare":
			_buy_shop_pack("rare", int(shop.get("buy_rare_cost_mp", 5)))
		"buy_memory":
			_buy_shop_pack("memory", int(shop.get("buy_memory_cost_mp", 7)))
		"remove":
			var remove_cost = int(shop.get("remove_cost_mp", 2))
			if not _spend_mp(remove_cost, "カード削除"):
				return
			_open_card_delete("day", false)
		"upgrade":
			var upgrade_cost = int(shop.get("upgrade_cost_mp", 2))
			if not _spend_mp(upgrade_cost, "カード強化"):
				return
			if _upgrade_random_cards(1) == 0:
				state.mp += upgrade_cost
				state.log_event("強化できるカードが無かったので MP を戻した。")
			state.phase = "day"
			_after_day_resolution()
		"leave":
			state.phase = "day"
			state.log_event("夢日記を閉じた。")
			_after_day_resolution()

func enter_night_node(index: int) -> void:
	if state.phase != "night_map":
		return
	if index != state.current_node_index:
		state.log_event("今はそのノードへ進めない。")
		return
	if state.pending_forced_event_id != "":
		var forced_id = state.pending_forced_event_id
		state.pending_forced_event_id = ""
		var forced_event = data.get_event(forced_id)
		if not forced_event.is_empty():
			state.log_event("逆流に引かれて予定外の夜イベントが発生した。")
			_open_event(forced_event, "night_map", true)
			return
	var node = state.night_nodes[index]
	match str(node.get("kind", "combat")):
		"combat":
			_resolve_battle("common")
		"event":
			_open_random_night_event()
		"elite_option":
			state.phase = "elite_offer"
			state.log_event("気配が濃い。エリートに挑むか、やり過ごすか。")
		"boss":
			_resolve_battle("boss")
		"final":
			state.phase = "final_choice"
			state.log_event("最後の扉の前だ。『見る』か『閉じる』かを選ぶ。")

func resolve_elite_offer(fight: bool) -> void:
	if state.phase != "elite_offer":
		return
	if fight:
		_resolve_battle("elite")
	else:
		state.log_event("危険な気配をやり過ごした。")
		state.phase = "night_map"
		_advance_after_node()

func resolve_final_choice(see: bool) -> void:
	if state.phase != "final_choice":
		return
	if see:
		_add_flag("final_choice_see")
		state.flags.erase("final_choice_close")
	else:
		_add_flag("final_choice_close")
		state.flags.erase("final_choice_see")
	var final_boss = data.final_boss(_is_true_ready())
	_resolve_battle("final", final_boss)

func choose_card_reward(index: int) -> void:
	if state.phase != "card_reward":
		return
	if index < 0 or index >= state.pending_card_choices.size():
		state.log_event("そのカードは選べない。")
		return
	var card = state.pending_card_choices[index]
	state.deck.append(card.duplicate(true))
	state.log_event("カード『%s』をデッキに加えた。" % str(card.get("name", "Unknown")))
	_close_card_subphase()

func skip_card_reward() -> void:
	if state.phase != "card_reward":
		return
	state.log_event("カード報酬を見送った。")
	_close_card_subphase()

func choose_card_delete(index: int) -> void:
	if state.phase != "card_delete":
		return
	if index < 0 or index >= state.pending_delete_choices.size():
		state.log_event("そのカードは削除できない。")
		return
	var deck_index = int(state.pending_delete_choices[index])
	if deck_index < 0 or deck_index >= state.deck.size():
		state.log_event("削除対象が不正になった。")
		_close_generic_subphase()
		return
	var removed = state.deck[deck_index]
	state.deck.remove_at(deck_index)
	state.log_event("カード『%s』を削除した。" % str(removed.get("name", "Unknown")))
	_close_generic_subphase()

func cancel_card_delete() -> void:
	if state.phase != "card_delete":
		return
	state.log_event("カード削除をやめた。")
	_close_generic_subphase()

func resolve_memory_choice(choice_id: String) -> void:
	if state.phase != "memory_choice":
		return
	var boss = state.pending_memory_boss
	var options = _ensure_dict(boss.get("victory_memory_choice", {}))
	var data_choice = _ensure_dict(options.get(choice_id, {}))
	if data_choice.is_empty():
		state.log_event("その記憶の扱いは選べない。")
		return
	match choice_id:
		"seal":
			_change_st(-int(data_choice.get("st_sub", 20)))
			_upgrade_random_cards(int(data_choice.get("upgrade_cards", 1)))
			state.log_event("記憶を封じた。ざわめきが少し静まる。")
		"touch":
			_add_flag(str(data_choice.get("flag", "")))
			_add_card_to_deck(str(data_choice.get("get_card", "")), 1)
			_change_bf(int(data_choice.get("bf_add", 0)))
			_change_st(int(data_choice.get("st_add", 0)))
			_add_random_curses(int(data_choice.get("add_curse", 0)))
			state.log_event("記憶に触れた。手触りが残ったまま離れない。")
		"write":
			var relic_id = str(data_choice.get("relic_id", ""))
			if relic_id != "" and not state.relics.has(relic_id):
				state.relics.append(relic_id)
			state.log_event("記憶を書き留めた。レリック『%s』を得た。" % relic_id)
			_change_st(int(data_choice.get("st_add", 0)))
	state.pending_memory_boss = {}
	state.phase = "night_map"
	_advance_after_node()

func status_text() -> String:
	var used = "-" if state.day_actions_used.is_empty() else ", ".join(state.day_actions_used)
	var relic_text = "なし" if state.relics.is_empty() else ", ".join(state.relics)
	var memory_flags = []
	for key in state.flags.keys():
		var name = str(key)
		if name.begins_with("mf"):
			memory_flags.append(name)
	memory_flags.sort()
	var memory_text = "なし" if memory_flags.is_empty() else ", ".join(memory_flags)
	return "Loop %d\nDay %d/7\nHP %d/%d\nMP %d\nAP %d\nEnergy %d\nBF %d\nST %d\nRetire %d\n残り昼行動 %d\n今日の行動 %s\nレリック %s\n記憶フラグ %s" % [
		state.loop_index,
		state.day,
		state.hp,
		state.max_hp,
		state.mp,
		state.ap,
		state.energy,
		state.bf,
		state.st,
		state.retire_count,
		state.day_actions_left,
		used,
		relic_text,
		memory_text
	]

func deck_text() -> String:
	return "枚数 %d\n%s" % [state.deck.size(), data.deck_summary(state.deck)]

func log_text() -> String:
	return "\n".join(state.log)

func narrative_text() -> String:
	match state.phase:
		"event":
			return "%s\n\n%s" % [str(state.current_event.get("title", "イベント")), str(state.current_event.get("text", ""))]
		"day":
			return "昼パート。固定イベントの後、2回まで行動できる。行動の重複は不可。"
		"shop":
			return "夢日記の店。MP を消費してカード購入、削除、強化ができる。"
		"night_map":
			return "夜パート。day_schedule のテンプレートに沿って進行する。"
		"elite_offer":
			return "E? ノード。エリートに挑むか、危険を避けるか。"
		"final_choice":
			return "FINAL ノード。『見る』を選べば条件次第で夜明け側の最終ボスへ進む。"
		"card_reward":
			return "カード報酬。データパックの cards.json から提示している。"
		"card_delete":
			return "不要なカードを1枚削除する。"
		"memory_choice":
			var boss_name = str(state.pending_memory_boss.get("name", "記憶"))
			return "%s を倒した後の記憶処理。seal / touch / write を選ぶ。" % boss_name
		"ended":
			return "%s\n\n%s" % [state.ending_title, state.ending_text]
		_:
			return state.last_message

func _open_fixed_day_event_if_any() -> void:
	for event_id_variant in data.fixed_events_for_day(state.day):
		var event_id = str(event_id_variant)
		if state.seen_events.has(event_id):
			continue
		var event = data.get_event(event_id)
		if _event_is_available(event):
			_open_event(event, "day", false)
			return
	state.phase = "day"

func _open_random_day_event(tag: String) -> void:
	var candidates = []
	for event in data.events_for_tag(tag):
		if _event_is_available(event):
			candidates.append(event)
	if candidates.is_empty():
		state.log_event("%s に対応する昼イベントが見つからなかった。" % tag)
		_after_day_resolution()
		return
	var event = candidates[rng.randi_range(0, candidates.size() - 1)]
	_open_event(event, "day", false)

func _open_tagged_event_by_id(event_id: String) -> void:
	var event = data.get_event(event_id)
	if event.is_empty():
		state.log_event("イベント %s が見つからない。" % event_id)
		_after_day_resolution()
		return
	_open_event(event, "day", false)

func _perform_nap() -> void:
	var nap = _ensure_dict(data.run_config.get("nap", {}))
	var gain = int(nap.get("base_mp_gain", 2))
	state.mp += gain
	state.log_event("昼寝した。MP +%d。" % gain)
	if rng.randf() <= float(nap.get("dream_chance", 0.15)):
		_open_random_day_event("nap_dream")
	else:
		_after_day_resolution()

func _after_day_resolution() -> void:
	state.phase = "day"
	if state.day_actions_left <= 0:
		_start_night()
	else:
		state.log_event("昼の残り行動は %d。" % state.day_actions_left)

func _start_night() -> void:
	state.phase = "night_map"
	state.night_nodes = _build_night_nodes()
	state.current_node_index = 0
	_apply_pending_backflow("night_start")
	_apply_night_prep_buffs()
	state.log_event("夜が来た。夢のダンジョンへ潜る。")

func _start_new_day() -> void:
	state.phase = "day"
	state.day_actions_left = 2
	state.day_actions_used = []
	state.night_nodes = []
	state.current_node_index = 0
	_apply_pending_backflow("morning")
	_open_fixed_day_event_if_any()

func _build_night_nodes() -> Array:
	var nodes = []
	for token_variant in data.night_template_for_day(state.day):
		var token = str(token_variant)
		match token:
			"C":
				nodes.append({"token": token, "kind": "combat", "label": "戦闘"})
			"?":
				nodes.append({"token": token, "kind": "event", "label": "夜イベント"})
			"E?":
				nodes.append({"token": token, "kind": "elite_option", "label": "エリート?"})
			"BOSS":
				nodes.append({"token": token, "kind": "boss", "label": "ボス"})
			"FINAL":
				nodes.append({"token": token, "kind": "final", "label": "FINAL"})
			_:
				nodes.append({"token": token, "kind": "event", "label": token})
	return nodes

func _open_random_night_event() -> void:
	var events = []
	for event in data.random_night_events():
		if _event_is_available(event):
			events.append(event)
	if events.is_empty():
		state.log_event("夜イベント候補が無い。")
		_advance_after_node()
		return
	var event = events[rng.randi_range(0, events.size() - 1)]
	_open_event(event, "night_map", true)

func _open_event(event: Dictionary, return_phase: String, advance_node: bool) -> void:
	var event_id = str(event.get("id", ""))
	if event_id != "":
		state.seen_events[event_id] = true
	state.phase = "event"
	state.current_event = event.duplicate(true)
	state.pending_return_phase = return_phase
	state.pending_advance_node = advance_node

func _resolve_battle(kind: String, forced_boss: Dictionary = {}) -> void:
	var enemy = _pick_enemy_for_kind(kind, forced_boss)
	var enemy_name = str(enemy.get("name", kind))
	var threat = _estimate_enemy_threat(enemy)
	if not state.pending_enemy_warp.is_empty():
		threat += int(_ensure_dict(state.pending_enemy_warp).get("str", 0)) * 2
		threat = int(round(threat * float(_ensure_dict(state.pending_enemy_warp).get("hp_mul", 1.0))))
		state.pending_enemy_warp = {}
	var player_attack = _estimate_player_attack()
	var player_guard = _estimate_player_guard()
	if state.first_battle_block_bonus > 0:
		player_guard += state.first_battle_block_bonus
		state.first_battle_block_bonus = 0
	if state.flags.has("book_sleep"):
		player_guard += 1
	var damage_taken = maxi(1, threat - int(player_guard * 0.35) - int(player_attack * 0.22) + rng.randi_range(-2, 2))
	state.hp -= damage_taken
	if state.hp <= 0:
		_handle_defeat(enemy_name)
		return
	var ap_gain = {"common": 12, "elite": 20, "boss": 30, "final": 40}.get(kind, 12)
	var mp_gain = {"common": 1, "elite": 2, "boss": 5, "final": 5}.get(kind, 1)
	state.ap += ap_gain
	state.mp += mp_gain
	state.log_event("%s に勝利。HP-%d / AP+%d / MP+%d。" % [enemy_name, damage_taken, ap_gain, mp_gain])
	match kind:
		"common":
			_open_card_reward("night_map", true, 3 + _consume_reward_choice_bonus(), "commonPlus")
		"elite":
			if state.elite_reward_boost > 0:
				state.reward_choice_bonus += state.elite_reward_boost
				state.elite_reward_boost = 0
			_open_card_reward("night_map", true, 3 + _consume_reward_choice_bonus(), "commonPlus")
		"boss":
			state.pending_memory_boss = enemy.duplicate(true)
			_open_card_reward("__boss_memory__", false, 3 + _consume_reward_choice_bonus(), "weighted")
		"final":
			_finish_run(true)

func _pick_enemy_for_kind(kind: String, forced_boss: Dictionary) -> Dictionary:
	match kind:
		"common":
			if data.common_enemies.is_empty():
				return {"name": "記憶の断片", "max_hp": 40, "pattern": []}
			return data.common_enemies[rng.randi_range(0, data.common_enemies.size() - 1)].duplicate(true)
		"elite":
			if data.elite_enemies.is_empty():
				return {"name": "濃い気配", "max_hp": 60, "pattern": []}
			return data.elite_enemies[rng.randi_range(0, data.elite_enemies.size() - 1)].duplicate(true)
		"boss":
			return data.boss_for_day(state.day)
		"final":
			return forced_boss.duplicate(true)
		_:
			return {"name": "影", "max_hp": 40, "pattern": []}

func _estimate_enemy_threat(enemy: Dictionary) -> int:
	var base = int(enemy.get("max_hp", 40) / 12)
	var pattern = _ensure_array(enemy.get("pattern", []))
	var actions = _ensure_dict(enemy.get("actions", {}))
	var action_pressure = 0
	var samples = mini(3, pattern.size())
	for i in range(samples):
		var action_id = str(pattern[i])
		var action_data = _ensure_dict(actions.get(action_id, {}))
		for effect in _ensure_array(action_data.get("effects", [])):
			var op = str(effect.get("op", ""))
			match op:
				"hp_damage":
					action_pressure += int(effect.get("amount", 0)) * int(effect.get("times", 1))
				"status_add":
					action_pressure += 2
				"block_add", "hp_heal":
					action_pressure += 1
	return maxi(6, base + int(action_pressure / maxi(1, samples)))

func _estimate_player_attack() -> int:
	var total = 0
	for card in state.deck:
		match str(card.get("type", "skill")):
			"attack":
				total += 3 if bool(card.get("upgraded", false)) else 2
			"skill":
				total += 1
		total += 1 if str(card.get("rarity", "common")) == "memory" else 0
	return total + state.energy + int(state.mp / 5)

func _estimate_player_guard() -> int:
	var total = 0
	for card in state.deck:
		match str(card.get("type", "attack")):
			"skill":
				total += 3 if bool(card.get("upgraded", false)) else 2
			"attack":
				total += 1
	if state.flags.has("book_mirror"):
		total += 2
	if state.flags.has("book_key"):
		total += 1
	return total

func _open_card_reward(return_phase: String, advance_node: bool, count: int, mode: String) -> void:
	state.phase = "card_reward"
	state.pending_card_choices = data.random_reward_cards(rng, count, mode)
	state.pending_delete_choices = []
	state.pending_return_phase = return_phase
	state.pending_advance_node = advance_node

func _open_card_delete(return_phase: String, advance_node: bool) -> void:
	state.phase = "card_delete"
	state.pending_card_choices = []
	state.pending_return_phase = return_phase
	state.pending_advance_node = advance_node
	state.pending_delete_choices = []
	for entry in data.removable_cards(state.deck):
		if state.pending_delete_choices.size() >= 8:
			break
		state.pending_delete_choices.append(int(entry.get("index", 0)))
	if state.pending_delete_choices.is_empty():
		state.log_event("削除できるカードがない。")
		_close_generic_subphase()

func _close_card_subphase() -> void:
	if state.pending_return_phase == "__boss_memory__":
		state.pending_card_choices = []
		state.pending_delete_choices = []
		state.pending_return_phase = ""
		state.pending_advance_node = false
		state.phase = "memory_choice"
		return
	_close_generic_subphase()

func _close_generic_subphase() -> void:
	var return_phase = state.pending_return_phase if state.pending_return_phase != "" else "day"
	var advance_node = state.pending_advance_node
	state.pending_card_choices = []
	state.pending_delete_choices = []
	_clear_pending_phase()
	state.phase = return_phase
	if advance_node:
		_advance_after_node()
	elif return_phase == "day":
		_after_day_resolution()

func _clear_pending_phase() -> void:
	state.pending_return_phase = ""
	state.pending_advance_node = false

func _advance_after_node() -> void:
	state.phase = "night_map"
	state.current_node_index += 1
	if state.current_node_index >= state.night_nodes.size():
		_finish_night()

func _finish_night() -> void:
	if state.day >= RunState.MAX_DAY:
		_finish_run(true)
		return
	state.day += 1
	state.hp = mini(state.max_hp, state.hp + 4)
	state.log_event("朝になった。Day %d へ進む。" % state.day)
	_start_new_day()

func _handle_defeat(source: String) -> void:
	state.retire_count += 1
	state.ap += 50
	state.hp = state.max_hp
	state.mp = maxi(0, state.mp - 3)
	state.pending_enemy_warp = {}
	state.pending_forced_event_id = ""
	state.pending_memory_boss = {}
	state.log_event("%s に敗北。夢から覚めて AP+50。" % source)
	if state.day >= RunState.MAX_DAY:
		_finish_run(false)
		return
	state.day += 1
	_start_new_day()

func _finish_run(cleared: bool) -> void:
	state.phase = "ended"
	var ending_id = _resolve_ending_id()
	var ending_info = _ensure_dict(data.ending_texts.get(ending_id, {}))
	state.ending_id = ending_id
	state.ending_title = str(ending_info.get("title", "Ending"))
	state.ending_text = data.load_res_text(str(ending_info.get("text_file", ""))).replace("{PLAYER}", "彼女")
	if state.ending_text == "":
		state.ending_text = "エンディング本文が見つからなかった。"
	state.log_event("%s / %s" % ["クリア" if cleared else "敗北", state.ending_title])

func _resolve_ending_id() -> String:
	if state.loop_index == 1:
		return str(data.ending_rules.get("loop1_fixed", "ed_hospital"))
	var checks = _ensure_array(data.ending_rules.get("checks", []))
	var default_id = "ed_normal"
	for rule in checks:
		if bool(rule.get("default", false)):
			default_id = str(rule.get("id", default_id))
			continue
		if _rule_matches(rule):
			return str(rule.get("id", default_id))
	return default_id

func _rule_matches(rule: Dictionary) -> bool:
	if rule.has("when_all"):
		return _conditions_all_true(_ensure_array(rule.get("when_all", [])))
	if rule.has("when_any"):
		return _conditions_any_true(_ensure_array(rule.get("when_any", [])))
	return bool(rule.get("default", false))

func _is_true_ready() -> bool:
	for rule in _ensure_array(data.ending_rules.get("checks", [])):
		if str(rule.get("id", "")) == "ed_true":
			return _rule_matches(rule)
	return false

func _event_is_available(event: Dictionary) -> bool:
	if event.is_empty():
		return false
	var event_id = str(event.get("id", ""))
	if bool(event.get("once_per_run", false)) and state.seen_events.has(event_id):
		return false
	return _conditions_all_true(_ensure_array(event.get("conditions", [])))

func _conditions_all_true(items: Array) -> bool:
	for item in items:
		if not _condition_true(_ensure_dict(item)):
			return false
	return true

func _conditions_any_true(items: Array) -> bool:
	for item in items:
		if _condition_true(_ensure_dict(item)):
			return true
	return false

func _condition_true(condition: Dictionary) -> bool:
	match str(condition.get("type", "")):
		"stat_cmp":
			var left = _stat_value(str(condition.get("stat", "")))
			var right = int(condition.get("value", 0))
			match str(condition.get("cmp", "==")):
				"==":
					return left == right
				">=":
					return left >= right
				"<=":
					return left <= right
				">":
					return left > right
				"<":
					return left < right
		"flag_has":
			return state.flags.has(str(condition.get("flag_id", "")))
		"flag_not":
			return not state.flags.has(str(condition.get("flag_id", "")))
		"chance":
			return rng.randf() <= float(condition.get("value", 0.0))
		"any":
			return _conditions_any_true(_ensure_array(condition.get("items", [])))
		"all":
			return _conditions_all_true(_ensure_array(condition.get("items", [])))
	return true

func _stat_value(stat: String) -> int:
	match stat:
		"day":
			return state.day
		"mp":
			return state.mp
		"bf":
			return state.bf
		"st":
			return state.st
		"retire_count":
			return state.retire_count
		"loop_index":
			return state.loop_index
		"hp":
			return state.hp
		"max_hp":
			return state.max_hp
		"ap":
			return state.ap
	return 0

func _apply_effects(effects: Array) -> void:
	for effect in effects:
		var e = _ensure_dict(effect)
		match str(e.get("op", "")):
			"hp_damage":
				state.hp = maxi(0, state.hp - int(e.get("amount", 0)))
				state.log_event("HP -%d。" % int(e.get("amount", 0)))
			"hp_heal":
				state.hp = mini(state.max_hp, state.hp + int(e.get("amount", 0)))
				state.log_event("HP +%d。" % int(e.get("amount", 0)))
			"mp_add":
				state.mp += int(e.get("amount", 0))
				state.log_event("MP +%d。" % int(e.get("amount", 0)))
			"bf_add":
				_change_bf(int(e.get("amount", 0)))
			"st_add":
				_change_st(int(e.get("amount", 0)))
			"st_sub":
				_change_st(-int(e.get("amount", 0)))
			"flag_add":
				_add_flag(str(e.get("flag_id", "")))
			"buff_add":
				_apply_buff(e)
			"queue_backflow_roll":
				_enqueue_backflow_roll()
			"card_add":
				_add_card_to_deck(str(e.get("card_id", "")), int(e.get("count", 1)))
			"card_upgrade":
				_upgrade_random_cards(int(e.get("count", 1)))

func _apply_buff(effect: Dictionary) -> void:
	var buff_id = str(effect.get("buff_id", ""))
	var meta = _ensure_dict(effect.get("meta", {}))
	var amount = int(meta.get("amount", 1))
	match buff_id:
		"next_night_block_start":
			state.first_battle_block_bonus += amount
			state.log_event("次の夜の最初の戦闘でブロック相当 +%d。" % amount)
		"next_night_heal_start":
			state.night_start_heal_bonus += amount
			state.log_event("次の夜開始時に HP +%d。" % amount)
		"night_reward_extra_choice":
			state.reward_choice_bonus += amount
			state.log_event("次のカード報酬の候補が +%d。" % amount)
		"night_elite_reward_boost":
			state.elite_reward_boost += amount
			state.log_event("次のエリート報酬が強化される。")
		_:
			state.log_event("バフ %s を受けた。" % buff_id)

func _apply_night_prep_buffs() -> void:
	if state.night_start_heal_bonus > 0:
		state.hp = mini(state.max_hp, state.hp + state.night_start_heal_bonus)
		state.log_event("夜の開始時回復で HP +%d。" % state.night_start_heal_bonus)
		state.night_start_heal_bonus = 0

func _buy_shop_pack(mode: String, cost: int) -> void:
	if not _spend_mp(cost, "%s 購入" % mode):
		return
	_open_card_reward("day", false, 3, mode)

func _spend_mp(cost: int, label: String) -> bool:
	if state.mp < cost:
		state.log_event("%s に必要な MP が足りない。(%d/%d)" % [label, state.mp, cost])
		return false
	state.mp -= cost
	state.log_event("%s に MP %d を使った。" % [label, cost])
	return true

func _consume_reward_choice_bonus() -> int:
	var bonus = state.reward_choice_bonus
	state.reward_choice_bonus = 0
	return bonus

func _upgrade_random_cards(count: int) -> int:
	var upgradable_indices = []
	for i in range(state.deck.size()):
		var card = state.deck[i]
		if card.get("upgrade") != null and not bool(card.get("upgraded", false)):
			upgradable_indices.append(i)
	var done = 0
	while done < count and not upgradable_indices.is_empty():
		var pick = rng.randi_range(0, upgradable_indices.size() - 1)
		var deck_index = int(upgradable_indices[pick])
		upgradable_indices.remove_at(pick)
		state.deck[deck_index] = data.upgrade_card(state.deck[deck_index])
		state.log_event("カード『%s』を強化した。" % str(state.deck[deck_index].get("name", "Unknown")))
		done += 1
	return done

func _add_card_to_deck(card_id: String, count: int) -> void:
	for _i in range(count):
		var card = data.get_card(card_id)
		if not card.is_empty():
			state.deck.append(card)
			state.log_event("カード『%s』を得た。" % str(card.get("name", card_id)))

func _add_random_curses(count: int) -> void:
	for _i in range(count):
		var curse_id = data.random_curse_id(rng)
		if curse_id != "":
			_add_card_to_deck(curse_id, 1)

func _add_flag(flag_id: String) -> void:
	if flag_id == "":
		return
	state.flags[flag_id] = true
	if flag_id.begins_with("mf"):
		persistent_memory_flags[flag_id] = true
	state.log_event("フラグ『%s』を得た。" % flag_id)

func _change_bf(amount: int) -> void:
	state.bf = clampi(state.bf + amount, 0, 30)
	state.log_event("BF %s%d。" % ["+" if amount >= 0 else "", amount])

func _change_st(amount: int) -> void:
	state.st = maxi(0, state.st + amount)
	state.log_event("ST %s%d。" % ["+" if amount >= 0 else "", amount])
	while state.st >= 100:
		state.st -= 100
		_enqueue_backflow_roll()

func _enqueue_backflow_roll() -> void:
	var stage = _bf_stage()
	var weights = _ensure_dict(_ensure_dict(data.backflow_events.get("stage_weights", {})).get(str(stage), {}))
	if weights.is_empty():
		return
	var roll = _weighted_key(weights)
	match roll:
		"mp_leak":
			var mp_amounts = _ensure_array(_ensure_dict(data.backflow_events.get("mp_leak_amount", {})).get(str(stage), [1]))
			var amount = int(mp_amounts[rng.randi_range(0, mp_amounts.size() - 1)])
			state.pending_backflow.append({"kind": "mp_leak", "amount": amount})
		"curse":
			var curse_counts = _ensure_array(_ensure_dict(data.backflow_events.get("curse_counts", {})).get(str(stage), [1]))
			var count = int(curse_counts[rng.randi_range(0, curse_counts.size() - 1)])
			state.pending_backflow.append({"kind": "curse_add", "count": count})
		"enemy_warp":
			var warp = _ensure_dict(_ensure_dict(data.backflow_events.get("enemy_warp", {})).get(str(stage), {}))
			state.pending_backflow.append({"kind": "enemy_warp", "data": warp})
		"forced_event":
			var ids = _ensure_array(data.backflow_events.get("forced_events", []))
			if not ids.is_empty():
				state.pending_backflow.append({"kind": "forced_event", "event_id": str(ids[rng.randi_range(0, ids.size() - 1)])})
	state.log_event("逆流の予兆が積み上がった。")

func _apply_pending_backflow(timing: String) -> void:
	if state.pending_backflow.is_empty():
		return
	var remaining = []
	for pending in state.pending_backflow:
		var item = _ensure_dict(pending)
		match str(item.get("kind", "")):
			"mp_leak":
				if timing == "morning" or timing == "night_start":
					var amount = int(item.get("amount", 1))
					state.mp = maxi(0, state.mp - amount)
					state.log_event("逆流で MP -%d。" % amount)
				else:
					remaining.append(item)
			"curse_add":
				if timing == "morning" or timing == "night_start":
					_add_random_curses(int(item.get("count", 1)))
					state.log_event("逆流で呪いがデッキに混ざった。")
				else:
					remaining.append(item)
			"enemy_warp":
				state.pending_enemy_warp = _ensure_dict(item.get("data", {})).duplicate(true)
				state.log_event("次の戦闘で敵が歪む。")
			"forced_event":
				state.pending_forced_event_id = str(item.get("event_id", ""))
				state.log_event("次のノードが逆流イベントに置き換わる。")
	state.pending_backflow = remaining

func _bf_stage() -> int:
	if state.bf <= 5:
		return 0
	if state.bf <= 11:
		return 1
	if state.bf <= 17:
		return 2
	if state.bf <= 23:
		return 3
	return 4

func _weighted_key(weights: Dictionary) -> String:
	var total = 0.0
	for key in weights.keys():
		total += float(weights[key])
	var roll = rng.randf_range(0.0, total)
	for key in weights.keys():
		roll -= float(weights[key])
		if roll <= 0.0:
			return str(key)
	return str(weights.keys()[0])

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
