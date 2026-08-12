extends RefCounted
class_name RunDirector

const DataStoreClass = preload("res://scripts/core/data_store.gd")
const SaveManagerClass = preload("res://scripts/core/save_manager.gd")
const RunStateClass = preload("res://scripts/core/run_state.gd")
const RETURN_AFTER_ELITE_RELIC_CARD = "__elite_card_reward__"
const RETURN_AFTER_BOSS_RELIC = "__boss_relic_reward__"

var state
var data = DataStoreClass.new()
var save_manager = SaveManagerClass.new()
var rng = RandomNumberGenerator.new()
var persistent_memory_flags = {}
var tutorial_cleared = false
var tutorial_unlocked = false
var seen_endings = []
var seen_event_ids = []
var run_history = []
var statistics = {}
var loop_index = 1

func _init() -> void:
	rng.randomize()

func setup(run_state, slot_id: int = SaveManagerClass.DEFAULT_SLOT, autoload: bool = true) -> void:
	state = run_state
	save_manager.set_current_slot(slot_id)
	persistent_memory_flags = {}
	tutorial_cleared = false
	tutorial_unlocked = false
	seen_endings = []
	seen_event_ids = []
	run_history = []
	statistics = _default_statistics()
	loop_index = 1
	if not autoload:
		return
	if not _load_saved_run():
		begin_new_run()
	else:
		save_run()

func current_slot() -> int:
	return save_manager.get_current_slot()

func has_saved_run(slot_id: int = -1) -> bool:
	return save_manager.has_save(slot_id)

func delete_saved_run(slot_id: int = -1) -> void:
	save_manager.delete_save(slot_id)

func begin_new_run(play_tutorial: bool = true, force_tutorial: bool = false) -> void:
	if state == null:
		return
	if state.phase == "ended":
		loop_index = maxi(loop_index, state.loop_index) + 1
	else:
		loop_index = maxi(loop_index, state.loop_index)
		if not play_tutorial and loop_index <= 1:
			loop_index = 2
	var tutorial_mode = force_tutorial or (play_tutorial and loop_index == 1)
	state.reset(data.run_config, data.starting_deck(), loop_index, persistent_memory_flags, tutorial_mode)
	_open_fixed_day_event_if_any()
	save_run()

func begin_new_game() -> void:
	# New Game resets the current run, but profile progress decides whether the
	# tutorial is still the next run to play.
	begin_new_run(not (tutorial_cleared or tutorial_unlocked))

func unlock_tutorial() -> void:
	tutorial_unlocked = true
	begin_new_run(false)

func begin_tutorial_replay() -> void:
	begin_new_run(true, true)

func is_tutorial_run() -> bool:
	return _is_tutorial_loop()

func completed_loop_count() -> int:
	return maxi(0, int(statistics.get("total_runs", 0)))

func display_loop_number() -> int:
	return maxi(1, completed_loop_count() + (0 if state != null and state.phase == "ended" else 1))

func save_run() -> bool:
	if state == null:
		return false
	var run_payload = state.to_dict()
	var payload = {
		"version": SaveManagerClass.SAVE_VERSION,
		"slot_id": save_manager.get_current_slot(),
		"profile": {
			"loop_index": loop_index,
			"persistent_memory_flags": persistent_memory_flags.duplicate(true),
			"tutorial_cleared": tutorial_cleared,
			"tutorial_unlocked": tutorial_unlocked,
			"seen_endings": seen_endings.duplicate(true),
			"seen_event_ids": seen_event_ids.duplicate(true),
			"run_history": run_history.duplicate(true),
			"statistics": statistics.duplicate(true),
			"rng_state": str(rng.state)
		},
		"run": run_payload,
		"meta": _build_save_meta(run_payload)
	}
	return save_manager.save_game(payload)

func _build_save_meta(run_payload: Dictionary) -> Dictionary:
	return {
		"day": int(run_payload.get("day", 1)),
		"phase": str(run_payload.get("phase", "day")),
		"loop_index": int(run_payload.get("loop_index", loop_index)),
		"completed_loops": completed_loop_count(),
		"display_loop": display_loop_number(),
		"hp": int(run_payload.get("hp", 0)),
		"max_hp": int(run_payload.get("max_hp", 0)),
		"mp": int(run_payload.get("mp", 0)),
		"st": int(run_payload.get("st", 0)),
		"touch_count": int(run_payload.get("touch_count", 0)),
		"distortion": int(run_payload.get("distortion", 0)),
		"final_route_id": str(run_payload.get("final_route_id", "")),
		"ending_id": str(run_payload.get("ending_id", "")),
		"ending_title": str(run_payload.get("ending_title", "")),
		"active_play_seconds": float(run_payload.get("active_play_seconds", 0.0)),
		"run_battle_count": int(run_payload.get("run_battle_count", 0)),
		"last_message": str(run_payload.get("last_message", ""))
	}

func perform_day_action(action: String) -> void:
	if state.phase != "day":
		return
	if state.day_actions_left <= 0:
		state.log_event("昼の行動はもう残っていない。")
		return
	var tutorial_lock_reason = _tutorial_day_action_locked_reason(action)
	if tutorial_lock_reason != "":
		state.log_event(tutorial_lock_reason)
		return
	if state.day_actions_used.has(action):
		state.log_event("その行動は今日はもう選べない。")
		return
	state.day_action_cancel_snapshot = {}
	var cancel_snapshot = state.to_dict()
	cancel_snapshot["day_action_cancel_snapshot"] = {}
	cancel_snapshot["__rng_state"] = str(rng.state)
	state.day_action_cancel_snapshot = cancel_snapshot
	state.day_actions_used.append(action)
	state.day_actions_left -= 1
	var day_action_mp_bonus = _relic_bonus_total("day_action_mp_add")
	if day_action_mp_bonus > 0:
		state.mp += day_action_mp_bonus
		state.log_event("レリック効果で MP +%d。" % day_action_mp_bonus)
	match action:
		"walk":
			_open_random_day_event("walk")
		"nap":
			_perform_nap()
		"chores":
			_open_random_day_event("chores")
		"shop":
			_open_tagged_event_by_id(_day_entry_event_id("shop"))
		"book":
			_perform_book()
		_:
			state.log_event("未定義の昼行動: %s" % action)
			_after_day_resolution()
	if state.phase != "event" or state.pending_return_phase != "day":
		state.day_action_cancel_snapshot = {}

func can_cancel_day_action() -> bool:
	return state != null and state.phase == "event" and state.pending_return_phase == "day" and not state.day_action_cancel_snapshot.is_empty()

func cancel_day_action() -> void:
	if not can_cancel_day_action():
		return
	var snapshot = state.day_action_cancel_snapshot.duplicate(true)
	var restored_rng_state = int(str(snapshot.get("__rng_state", str(rng.state))))
	snapshot.erase("__rng_state")
	state.from_dict(snapshot)
	rng.state = restored_rng_state
	state.log_event("昼行動の選択に戻った。")

func resolve_event_choice(index: int) -> void:
	if state.phase != "event":
		return
	var event = state.current_event
	var choices = _ensure_array(event.get("choices", []))
	if index < 0 or index >= choices.size():
		state.log_event("その選択肢は選べない。")
		return
	var choice = _ensure_dict(choices[index])
	var selected_book_id = _book_id_from_choice(choice)
	if _event_is_book_selection(event) and selected_book_id != "":
		state.day_action_cancel_snapshot = {}
		choose_book(selected_book_id)
		return
	state.day_action_cancel_snapshot = {}
	state.log_event("%s: %s" % [str(event.get("title", "イベント")), str(choice.get("label", "選択"))])
	var immediate_effects = []
	var ambush_effects = []
	var selected_upgrade_count = 0
	for effect_variant in _ensure_array(choice.get("effects", [])):
		var effect = _ensure_dict(effect_variant)
		if str(effect.get("op", "")) == "event_ambush":
			ambush_effects.append(effect)
		elif str(effect.get("op", "")) == "card_upgrade" and str(effect.get("selection", "random")) == "choose":
			selected_upgrade_count += maxi(0, int(effect.get("count", 1)))
		else:
			immediate_effects.append(effect)
	_apply_effects(immediate_effects)
	if state.hp <= 0:
		_handle_defeat("イベント")
		return
	if selected_upgrade_count > 0 and not ambush_effects.is_empty():
		state.current_event["_pending_ambush_effects"] = ambush_effects.duplicate(true)
		state.current_event["_pending_goto_target"] = str(choice.get("goto", ""))
		state.current_event["_pending_return_phase"] = state.pending_return_phase
		state.current_event["_pending_advance_node"] = state.pending_advance_node
		_open_card_upgrade("event", false, selected_upgrade_count)
		return
	if _resolve_event_ambushes(ambush_effects):
		return
	var goto_target = str(choice.get("goto", ""))
	if goto_target == "" and _open_question_positive_bonus(event):
		if selected_upgrade_count > 0:
			state.current_event["_pending_return_phase"] = state.pending_return_phase
			state.current_event["_pending_advance_node"] = state.pending_advance_node
			_open_card_upgrade("event", false, selected_upgrade_count)
		return
	state.current_event = {}
	if goto_target == "__open_shop__":
		_enter_shop(true)
		return
	if selected_upgrade_count > 0:
		_open_card_upgrade(state.pending_return_phase, state.pending_advance_node, selected_upgrade_count)
		return
	if state.pending_advance_node:
		var return_phase = state.pending_return_phase
		_clear_pending_phase()
		state.phase = return_phase
		_advance_after_node()
		return
	var next_phase = state.pending_return_phase if state.pending_return_phase != "" else "day"
	_clear_pending_phase()
	if next_phase == "__night_intro__":
		_open_night_map()
		return
	state.phase = next_phase
	if next_phase == "day":
		_after_day_resolution()

func _resolve_event_ambushes(effects: Array) -> bool:
	for effect_variant in effects:
		var effect = _ensure_dict(effect_variant)
		var chance = clampf(float(effect.get("chance", 1.0)), 0.0, 1.0)
		if rng.randf() > chance:
			continue
		state.current_event = {}
		_clear_pending_phase()
		if _relic_bonus_total("question_ambush_avoid") > 0:
			state.log_event("小さな羅針盤が危険を示した。不意打ちを回避した。")
			_advance_after_node()
			return true
		state.log_event("物陰から敵が現れた。不意打ち戦闘に入る。")
		_start_encounter_for_kind(str(effect.get("kind", "common")), str(effect.get("encounter_template_id", "")))
		return true
	return false

func resolve_shop(option: String) -> void:
	if state.phase != "shop":
		return
	var shop = _ensure_dict(data.run_config.get("shop", {}))
	if option.begins_with("buy_card_"):
		_buy_shop_card(int(option.trim_prefix("buy_card_")))
		return
	if option.begins_with("buy_relic_"):
		_buy_shop_relic(int(option.trim_prefix("buy_relic_")))
		return
	match option:
		"remove":
			if not can_use_shop_remove():
				state.log_event("この周回ではもうカード削除できない。")
				return
			state.pending_shop_remove_cost = shop_remove_cost()
			_open_card_delete("shop", false)
		"upgrade":
			if bool(state.flags.get("shop_upgrade_used_this_visit", false)):
				state.log_event("この来店ではもう強化した。")
				return
			var upgrade_cost = int(shop.get("upgrade_cost_mp", 2))
			if not _spend_mp(upgrade_cost, "カード強化"):
				return
			_open_card_upgrade("shop", false, 1)
			if state.phase != "card_upgrade":
				state.mp += upgrade_cost
				state.log_event("強化できるカードが無かったので MP を戻した。")
			else:
				state.flags["shop_upgrade_used_this_visit"] = true
		"leave":
			state.shop_card_offers = []
			state.shop_relic_offers = []
			state.phase = "day"
			state.log_event("夢日記を閉じた。")
			_after_day_resolution()

func shop_card_cost(card: Dictionary) -> int:
	var shop = _ensure_dict(data.run_config.get("shop", {}))
	match str(card.get("rarity", "common")):
		"rare":
			return int(shop.get("buy_rare_cost_mp", 5))
		"uncommon":
			return int(shop.get("buy_uncommon_cost_mp", 3))
		"memory":
			return int(shop.get("buy_memory_cost_mp", 7))
		_:
			return int(shop.get("buy_common_cost_mp", 2))

func shop_relic_cost(relic: Dictionary) -> int:
	var shop = _ensure_dict(data.run_config.get("shop", {}))
	match str(relic.get("rarity", "common")):
		"rare":
			return int(shop.get("buy_relic_rare_cost_mp", 8))
		"uncommon":
			return int(shop.get("buy_relic_uncommon_cost_mp", 6))
		_:
			return int(shop.get("buy_relic_common_cost_mp", 4))

func shop_remove_limit() -> int:
	return 2 + _relic_bonus_total("shop_remove_extra")

func shop_remove_cost() -> int:
	if _shop_has_free_remove():
		return 0
	var shop = _ensure_dict(data.run_config.get("shop", {}))
	var base_cost = int(shop.get("remove_cost_mp", 2))
	var multiplier = 1.0
	for relic_id_variant in state.relics:
		var passive = _ensure_dict(data.get_relic(str(relic_id_variant)).get("passive", {}))
		if passive.has("shop_remove_cost_mul"):
			multiplier *= float(passive.get("shop_remove_cost_mul", 1.0))
	return maxi(1, int(ceil(float(base_cost) * multiplier)))

func shop_remove_remaining() -> int:
	return maxi(0, shop_remove_limit() - state.shop_remove_used)

func can_use_shop_remove() -> bool:
	return state.shop_remove_used < shop_remove_limit()

func _enter_shop(force_roll: bool = false) -> void:
	state.phase = "shop"
	state.flags["shop_upgrade_used_this_visit"] = false
	_ensure_shop_card_offers(force_roll)
	_ensure_shop_relic_offers(force_roll)

func _ensure_shop_card_offers(force_roll: bool = false) -> void:
	if not force_roll and state.shop_card_offers.size() >= 6:
		return
	var offers = []
	var used_ids = {}
	while offers.size() < 6:
		var offer = _roll_shop_card_offer(used_ids)
		if offer.is_empty():
			break
		offers.append(offer)
		used_ids[str(offer.get("id", ""))] = true
	while offers.size() < 6:
		offers.append({})
	state.shop_card_offers = offers

func _ensure_shop_relic_offers(force_roll: bool = false) -> void:
	if not force_roll and not state.shop_relic_offers.is_empty():
		return
	state.shop_relic_offers = data.random_relic_choices(rng, 3, ["common", "uncommon", "rare"], "shop", state.relics)

func _shop_card_rarity_weights() -> Dictionary:
	if state.day <= 2:
		return {"common": 70, "uncommon": 30, "rare": 0}
	if state.day <= 5:
		return {"common": 50, "uncommon": 40, "rare": 10}
	return {"common": 30, "uncommon": 50, "rare": 20}

func _roll_shop_card_offer(exclude_ids: Dictionary) -> Dictionary:
	var weights = _shop_card_rarity_weights()
	var rarity_order = ["common", "uncommon", "rare"]
	var weighted_rarities = []
	var total_weight = 0
	for rarity_variant in rarity_order:
		var rarity = str(rarity_variant)
		var weight = int(weights.get(rarity, 0))
		if weight <= 0:
			continue
		if _pick_shop_card_from_rarity(rarity, exclude_ids).is_empty():
			continue
		total_weight += weight
		weighted_rarities.append({"rarity": rarity, "weight": weight})
	if total_weight > 0:
		var roll = rng.randi_range(1, total_weight)
		var running = 0
		for entry_variant in weighted_rarities:
			var entry = _ensure_dict(entry_variant)
			running += int(entry.get("weight", 0))
			if roll <= running:
				return _pick_shop_card_from_rarity(str(entry.get("rarity", "common")), exclude_ids)
	for rarity_variant in rarity_order:
		var fallback_card = _pick_shop_card_from_rarity(str(rarity_variant), exclude_ids)
		if not fallback_card.is_empty():
			return fallback_card
	return {}

func _pick_shop_card_from_rarity(rarity: String, exclude_ids: Dictionary) -> Dictionary:
	var pool = []
	for card_variant in _ensure_array(data.rarity_pools.get(rarity, [])):
		var card = _ensure_dict(card_variant)
		var card_id = str(card.get("id", ""))
		if card_id == "" or exclude_ids.has(card_id):
			continue
		if state.day < int(card.get("unlock_day", 1)):
			continue
		if state.day < 3 and str(card.get("type", "")) == "power" and rarity == "rare":
			continue
		if _owned_unique_power_ids().has(card_id) and bool(_ensure_dict(card.get("power", {})).get("unique", false)):
			continue
		pool.append(card.duplicate(true))
	if pool.is_empty():
		return {}
	return _ensure_dict(pool[rng.randi_range(0, pool.size() - 1)]).duplicate(true)

func _buy_shop_card(index: int) -> void:
	if index < 0 or index >= state.shop_card_offers.size():
		state.log_event("そのカードは並んでいない。")
		return
	var card = _ensure_dict(state.shop_card_offers[index])
	if card.is_empty():
		state.log_event("その枠は売り切れだ。")
		return
	var cost = shop_card_cost(card)
	if not _spend_mp(cost, "カード購入"):
		return
	state.deck.append(card.duplicate(true))
	state.shop_card_offers[index] = {}
	state.log_event("店でカード『%s』を買った。" % str(card.get("name", "Unknown")))

func _buy_shop_relic(index: int) -> void:
	if index < 0 or index >= state.shop_relic_offers.size():
		state.log_event("そのレリックは並んでいない。")
		return
	var relic = _ensure_dict(state.shop_relic_offers[index])
	if relic.is_empty():
		state.log_event("その枠は売り切れだ。")
		return
	var cost = shop_relic_cost(relic)
	if not _spend_mp(cost, "レリック購入"):
		return
	if _grant_relic(str(relic.get("id", ""))):
		state.shop_relic_offers[index] = {}

func _shop_has_free_remove() -> bool:
	return _relic_bonus_total("shop_remove_free") > 0 and not bool(state.flags.get("shop_free_remove_used", false))

func enter_night_node(index: int) -> void:
	if state.phase != "night_map":
		return
	if not _available_night_node_indices().has(index):
		state.log_event("今はそのノードへ進めない。")
		return
	_claim_night_node(index)
	var forced_id = _consume_pending_forced_event()
	if forced_id != "":
		var forced_event = data.get_event(forced_id)
		if not forced_event.is_empty():
			state.log_event("逆流に引かれて予定外の夜イベントが発生した。")
			_open_event(forced_event, "night_map", true)
			return
	var node = _ensure_dict(state.night_nodes[index])
	match str(node.get("kind", "combat")):
		"combat":
			_start_encounter_for_kind("common", str(node.get("encounter_template_id", "")))
			if state.phase == "battle":
				state.battle["tutorial_step"] = int(node.get("tutorial_step", 0))
		"event":
			_open_random_night_event()
		"rest":
			state.phase = "rest"
			state.log_event("小休止に辿り着いた。息を整える。")
		"elite", "elite_option":
			_start_encounter_for_kind("elite")
		"treasure":
			_open_relic_reward("night_map", true, 3, "treasure_day%d" % state.day, ["common", "uncommon", "rare"])
		"boss":
			_start_encounter_for_kind("boss")
		"final":
			_enter_finale()

func resolve_rest(option: String) -> void:
	if state.phase != "rest":
		return
	match option:
		"heal":
			var heal_ratio = 0.3 + _relic_bonus_float_total("rest_heal_ratio_add")
			var heal_amount = maxi(6, int(ceil(float(state.max_hp) * heal_ratio)))
			state.hp = mini(state.max_hp, state.hp + heal_amount)
			state.log_event("小休止で HP +%d。" % heal_amount)
			_advance_after_node()
		"delete":
			_open_card_delete("night_map", true)
		"card":
			_open_card_reward("night_map", true, _reward_choice_count(3), "commonPlus")
		_:
			state.log_event("未定義の休憩行動: %s" % option)

func resolve_final_choice(_see: bool) -> void:
	if state.phase != "final_choice":
		return
	_enter_finale()

func play_battle_card(index: int) -> void:
	if state.phase != "battle":
		return
	var battle = _battle()
	var hand = _ensure_array(battle.get("hand", []))
	if index < 0 or index >= hand.size():
		state.log_event("そのカードは手札にない。")
		return
	var card = _ensure_dict(hand[index])
	if bool(card.get("locked", false)):
		state.log_event("『%s』は封鎖されていて使えない。" % str(card.get("name", "カード")))
		return
	if str(card.get("type", "")) == "power" and bool(_ensure_dict(card.get("power", {})).get("unique", false)) and _has_active_power(str(card.get("base_id", card.get("id", "")))):
		state.log_event("『%s』は既に発動している。" % str(card.get("name", "パワー")))
		return
	var target_blocked_reason = _card_target_blocked_reason(card)
	if target_blocked_reason != "":
		state.log_event(target_blocked_reason)
		return
	var cost = int(card.get("cost", -1))
	if cost < 0:
		state.log_event("『%s』はプレイできない。" % str(card.get("name", "カード")))
		return
	if cost > int(battle.get("energy", 0)):
		state.log_event("エナジーが足りない。")
		return
	hand.remove_at(index)
	battle["hand"] = hand
	battle["energy"] = int(battle.get("energy", 0)) - cost
	battle["played_this_turn"] = int(battle.get("played_this_turn", 0)) + 1
	battle["attacks_played_this_turn"] = int(battle.get("attacks_played_this_turn", 0)) + (1 if str(card.get("type", "")) == "attack" else 0)
	battle["skills_played_this_turn"] = int(battle.get("skills_played_this_turn", 0)) + (1 if str(card.get("type", "")) == "skill" else 0)
	state.log_event("『%s』を使用。%s" % [str(card.get("name", "カード")), _card_target_debug_text(card)])
	if str(card.get("type", "")) == "power":
		_append_battle_card("exhaust_pile", card)
		_activate_power(card)
		_apply_relic_power_play_effects()
		_handle_enemy_power_reactions()
		_handle_power_card_played(card)
		_flush_battle_backflows()
		_sync_enemy_phase()
		_update_enemy_intent()
		return
	_queue_card_after_combat_effects(card)
	_apply_battle_effects(_ensure_array(card.get("effects", [])), "player", "enemy", card)
	if state.phase == "battle" and str(card.get("type", "")) == "skill":
		var skill_heal = _relic_bonus_total("skill_play_heal_add")
		if skill_heal > 0:
			_heal_side("player", skill_heal)
			state.log_event("レリック効果で HP +%d。" % skill_heal)
	_handle_player_card_specials(card)
	if state.phase != "battle":
		return
	_handle_power_card_played(card)
	if state.phase != "battle":
		return
	_append_battle_card("exhaust_pile" if bool(card.get("exhaust", false)) else "discard_pile", card)
	_flush_battle_backflows()
	_sync_enemy_phase()
	_update_enemy_intent()

func end_battle_turn() -> void:
	if state.phase != "battle":
		return
	_clear_leftover_energy()
	_apply_hand_end_turn_effects()
	if state.phase != "battle":
		return
	_discard_hand_all()
	_handle_player_end_turn_specials()
	_tick_statuses("player")
	_tick_decaying_buffs("player")
	_flush_battle_backflows()
	_execute_enemy_turn()

func can_escape_battle() -> bool:
	return battle_escape_unavailable_reason() == ""

func battle_escape_unavailable_reason() -> String:
	if state.phase != "battle":
		return "戦闘中ではない。"
	var battle = _battle()
	var kind = str(battle.get("kind", "common"))
	if kind == "boss" or kind == "final":
		return "ボス戦では逃げられない。"
	if int(battle.get("turn", 1)) < 4:
		return "3ターン経過後に逃げられる。"
	return ""

func battle_escape_gain() -> int:
	if state.phase != "battle":
		return 0
	return _battle_escape_gain_for_kind(str(_battle().get("kind", "common")))

func _battle_escape_gain_for_kind(kind: String) -> int:
	match kind:
		"elite":
			return 4
		"common":
			return 2
		_:
			return 0

func escape_battle() -> void:
	if state.phase != "battle":
		return
	var blocked_reason = battle_escape_unavailable_reason()
	if blocked_reason != "":
		state.log_event(blocked_reason)
		return
	var battle = _battle().duplicate(true)
	var kind = str(battle.get("kind", "common"))
	var enemy_name = _enemy_group_name()
	var gain = _battle_escape_gain_for_kind(kind)
	_apply_after_combat_effects(battle)
	state.battle = {}
	_apply_relic_battle_end_effects(false)
	state.phase = "night_map"
	_add_escape_score(gain, "%s から逃げ出した。" % enemy_name)
	state.log_event("%s から逃走した。" % enemy_name)
	_advance_after_node()

func debug_win_battle() -> void:
	if state.phase != "battle":
		return
	state.log_event("DEBUG: 戦闘を即時勝利にした。")
	_on_battle_victory()

func debug_defeat_current_enemy() -> void:
	if state.phase != "battle":
		return
	var enemy_index = _current_enemy_index()
	var enemy_state = _current_enemy_state()
	if enemy_index < 0 or enemy_state.is_empty():
		return
	var lethal_damage = int(enemy_state.get("hp", 0)) + int(enemy_state.get("block", 0))
	state.log_event("DEBUG: %s に一撃必殺。" % _enemy_display_name(enemy_state))
	_apply_damage_to_side("enemy", maxi(1, lethal_damage))
	_handle_enemy_defeated(enemy_index)

func debug_start_encounter_template(template_id: String) -> void:
	var template = data.get_encounter_template(template_id)
	if template.is_empty():
		state.log_event("DEBUG: encounter_template が見つからない: %s" % template_id)
		return
	var kind = str(template.get("kind", "common"))
	var enemies = _build_battle_enemies_from_template(kind, template_id)
	if enemies.is_empty():
		state.log_event("DEBUG: encounter_template から敵を生成できない: %s" % template_id)
		return
	state.pending_return_phase = "night_map"
	state.pending_advance_node = false
	_start_battle_with_enemies(kind, enemies, template_id)
	state.log_event("DEBUG: encounter_template %s を開始。" % template_id)

func choose_card_reward(index: int) -> void:
	if state.phase != "card_reward":
		return
	if index < 0 or index >= state.pending_card_choices.size():
		state.log_event("そのカードは選べない。")
		return
	var card = _ensure_dict(state.pending_card_choices[index])
	state.deck.append(card.duplicate(true))
	state.log_event("カード『%s』をデッキに加えた。" % str(card.get("name", "Unknown")))
	_close_card_subphase()

func choose_relic_reward(index: int) -> void:
	if state.phase != "relic_reward":
		return
	if index < 0 or index >= state.pending_relic_choices.size():
		state.log_event("そのレリックは選べない。")
		return
	var relic = _ensure_dict(state.pending_relic_choices[index])
	var relic_id = str(relic.get("id", ""))
	_grant_relic(relic_id)
	var return_phase = state.pending_return_phase
	var advance_node = state.pending_advance_node
	state.pending_relic_choices = []
	state.pending_card_choices = []
	state.pending_delete_choices = []
	_clear_pending_phase()
	if return_phase == RETURN_AFTER_ELITE_RELIC_CARD:
		_open_card_reward("night_map", advance_node, _reward_choice_count(3), "commonPlus")
		return
	if return_phase == "__boss_memory__":
		state.phase = "memory_choice"
		return
	state.phase = return_phase if return_phase != "" else "day"
	if advance_node:
		_advance_after_node()
	elif state.phase == "day":
		_after_day_resolution()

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
	var removed = _ensure_dict(state.deck[deck_index])
	if state.pending_return_phase == "shop" and state.pending_shop_remove_cost >= 0:
		if state.pending_shop_remove_cost > 0:
			if not _spend_mp(state.pending_shop_remove_cost, "カード削除"):
				return
		else:
			state.flags["shop_free_remove_used"] = true
			state.log_event("レリック効果でカード削除が無料になった。")
		state.shop_remove_used += 1
		state.pending_shop_remove_cost = -1
	state.deck.remove_at(deck_index)
	state.log_event("カード『%s』を削除した。" % str(removed.get("name", "Unknown")))
	_close_generic_subphase()

func choose_card_upgrade(index: int) -> void:
	if state.phase != "card_upgrade":
		return
	if index < 0 or index >= state.pending_upgrade_choices.size():
		state.log_event("そのカードは強化できない。")
		return
	var deck_index = int(state.pending_upgrade_choices[index])
	if deck_index < 0 or deck_index >= state.deck.size():
		state.log_event("強化対象が不正になった。")
		_close_card_upgrade_subphase()
		return
	var before = _ensure_dict(state.deck[deck_index]).duplicate(true)
	if before.get("upgrade") == null or bool(before.get("upgraded", false)):
		state.log_event("そのカードは強化できない。")
		_refresh_card_upgrade_choices()
		return
	var after = data.upgrade_card(before)
	state.deck[deck_index] = after
	state.log_event("強化：%s" % _card_upgrade_result_text(before, after))
	state.pending_upgrade_count = maxi(0, state.pending_upgrade_count - 1)
	if state.pending_upgrade_count <= 0:
		_close_card_upgrade_subphase()
		return
	_refresh_card_upgrade_choices()
	if state.pending_upgrade_choices.is_empty():
		_close_card_upgrade_subphase()

func cancel_card_delete() -> void:
	if state.phase != "card_delete":
		return
	state.pending_shop_remove_cost = -1
	state.log_event("カード削除をやめた。")
	_close_generic_subphase()

func cancel_card_upgrade() -> void:
	if state.phase != "card_upgrade":
		return
	if state.pending_return_phase == "shop" and bool(state.flags.get("shop_upgrade_used_this_visit", false)):
		var shop = _ensure_dict(data.run_config.get("shop", {}))
		var upgrade_cost = int(shop.get("upgrade_cost_mp", 2))
		state.mp += upgrade_cost
		state.flags["shop_upgrade_used_this_visit"] = false
		state.log_event("カード強化をキャンセルし、MP %dを戻した。" % upgrade_cost)
	else:
		state.log_event("カード強化をキャンセルした。")
	_close_card_upgrade_subphase()

func resolve_memory_choice(choice_id: String) -> void:
	if state.phase != "memory_choice":
		return
	var boss = _ensure_dict(state.pending_memory_boss)
	var options = _ensure_dict(boss.get("victory_memory_choice", {}))
	var data_choice = _ensure_dict(options.get(choice_id, {}))
	var spec_choice = memory_choice_spec(choice_id)
	var effects = _ensure_dict(spec_choice.get("effects", {}))
	if choice_id != "seal" and choice_id != "touch" and choice_id != "write":
		state.log_event("その記憶の扱いは選べない。")
		return
	state.log_event("%s: %s" % [str(spec_choice.get("label", choice_id)), str(spec_choice.get("subtext", ""))])
	for line_variant in _ensure_array(spec_choice.get("response_lines", [])):
		state.log_event(str(line_variant))
	_change_st(int(effects.get("st", 0)))
	var mp_delta = int(effects.get("mp", 0))
	if mp_delta != 0:
		state.mp += mp_delta
		state.log_event("MP %s%d。" % ["+" if mp_delta >= 0 else "", mp_delta])
	var touch_delta = int(effects.get("touch", 0))
	if touch_delta != 0:
		state.touch_count += touch_delta
		state.log_event("Touch %s%d。" % ["+" if touch_delta >= 0 else "", touch_delta])
	_change_distortion(int(effects.get("distortion", 0)), str(spec_choice.get("label", choice_id)))
	for line_variant in _ensure_array(spec_choice.get("effect_flavor_lines", [])):
		state.log_event(str(line_variant))
	state.memory_choices.append({"day": state.day, "choice": choice_id})
	_add_flag("run_day%d_%s_chosen" % [state.day, choice_id])
	match choice_id:
		"seal":
			_upgrade_random_cards(int(data_choice.get("upgrade_cards", 0)))
		"touch":
			_add_memory_choice_flag(choice_id)
			_add_card_to_deck(str(data_choice.get("get_card", "")), 1)
			_add_random_curses(int(data_choice.get("add_curse", 0)))
		"write":
			_add_memory_choice_flag(choice_id)
			_grant_relic(str(data_choice.get("relic_id", "")))
	state.pending_memory_boss = {}
	state.phase = "night_map"
	_advance_after_node()

func memory_choice_spec(choice_id: String) -> Dictionary:
	var spec = data.memory_choice_for_day(state.day, _content_loop_index())
	var choices = _ensure_dict(spec.get("choices", {}))
	return _ensure_dict(choices.get(choice_id, {})).duplicate(true)

func current_memory_choice_data() -> Dictionary:
	return data.memory_choice_for_day(state.day, _content_loop_index())

func _add_memory_choice_flag(choice_id: String) -> void:
	var flag_id = _memory_choice_flag_id(state.day, choice_id)
	if flag_id == "":
		return
	if _is_tutorial_loop():
		state.flags[flag_id] = true
		state.log_event("フラグ『%s』を得た。" % flag_id)
	else:
		_add_flag(flag_id)

func _memory_choice_flag_id(day: int, choice_id: String) -> String:
	match choice_id:
		"touch":
			return {
				2: "mf_day2_touched_truth",
				4: "mf_day4_contact_memory",
				6: "mf_day6_touched_name"
			}.get(day, "")
		"write":
			return {
				2: "mf_day2_written_truth",
				4: "mf_day4_written_record",
				6: "mf_day6_written_room"
			}.get(day, "")
	return ""

func status_text() -> String:
	var used = "-" if state.day_actions_used.is_empty() else ", ".join(state.day_actions_used)
	var relic_names = []
	for relic_id_variant in state.relics:
		relic_names.append(data.relic_name(str(relic_id_variant)))
	var relic_text = "なし" if relic_names.is_empty() else ", ".join(relic_names)
	var memory_flags = []
	for key in state.flags.keys():
		var name = str(key)
		if name.begins_with("mf"):
			memory_flags.append(name)
	memory_flags.sort()
	var memory_text = "なし" if memory_flags.is_empty() else ", ".join(memory_flags)
	var reading_text = "なし"
	var reading_items = []
	for book_id in ["book_sleep", "book_key", "book_mirror"]:
		var progress = int(state.book_progress.get(book_id, 0))
		if progress > 0 or state.completed_books.has(book_id):
			var reads_required = book_reads_required(book_id)
			reading_items.append("%s %d/%d" % [_book_title(book_id), mini(reads_required, progress), reads_required])
	if not reading_items.is_empty():
		reading_text = ", ".join(reading_items)
	var text = "Loop %d\nDay %d/7\nHP %d/%d\nMP %d\nTouch %d\nBase Energy %d\n逆流値 %d/100（累計%d回）\n読書 %s\n残り昼行動 %d\n今日の行動 %s\nレリック %s\n記憶フラグ %s" % [
		display_loop_number(),
		state.day,
		state.hp,
		state.max_hp,
		state.mp,
		state.touch_count,
		state.energy,
		state.st,
		state.backflow_total_count,
		reading_text,
		state.day_actions_left,
		used,
		relic_text,
		memory_text
	]
	if state.phase == "battle":
		var battle = _battle()
		text += "\n\nBattle Turn %d\nEnergy %d\nPlayer Block %d\nEnemies %s" % [
			int(battle.get("turn", 1)),
			int(battle.get("energy", 0)),
			int(battle.get("player_block", 0)),
			_enemy_group_status_line()
		]
	return text

func deck_text() -> String:
	if state.phase == "battle":
		return battle_summary_text()
	var relic_block = data.relic_summary(state.relics)
	return "枚数 %d\n%s\n\nRelics\n%s\n\nTouch %d" % [state.deck.size(), data.deck_summary(state.deck), relic_block, state.touch_count]

func battle_summary_text() -> String:
	if state.phase != "battle":
		return deck_text()
	var battle = _battle()
	var hand = _ensure_array(battle.get("hand", []))
	var hand_lines = []
	for i in range(hand.size()):
		hand_lines.append(_battle_hand_summary_line(i, _ensure_dict(hand[i])))
	var hand_text = "手札なし" if hand_lines.is_empty() else "\n".join(hand_lines)
	return "敵\n%s\n選択中状態: %s\n次行動: %s\n\nプレイヤー\nEnergy %d/%d  Block %d\n状態: %s\n発動中パワー: %s\n\nカード束\n手札 %d  山札 %d  捨て札 %d  廃棄 %d\n\n手札\n%s" % [
		_enemy_group_status_text(),
		_status_summary_for_ui("enemy"),
		str(battle.get("next_intent", "待機")),
		int(battle.get("energy", 0)),
		int(battle.get("max_energy", state.energy)),
		int(battle.get("player_block", 0)),
		_status_summary_for_ui("player"),
		active_power_summary(),
		hand.size(),
		_ensure_array(battle.get("draw_pile", [])).size(),
		_ensure_array(battle.get("discard_pile", [])).size(),
		_ensure_array(battle.get("exhaust_pile", [])).size(),
		hand_text
	]

func _enemy_group_status_line() -> String:
	var parts = []
	for enemy_state_variant in _ensure_array(_battle().get("enemies", [])):
		var enemy_state = _ensure_dict(enemy_state_variant)
		if not bool(enemy_state.get("alive", true)) or int(enemy_state.get("hp", 0)) <= 0:
			continue
		var enemy = _ensure_dict(enemy_state.get("data", {}))
		parts.append("%s:%s %d/%d" % [
			_enemy_row_label(str(enemy_state.get("row", ""))),
			str(enemy.get("name", "敵")),
			int(enemy_state.get("hp", 0)),
			int(enemy_state.get("max_hp", 0))
		])
	return ", ".join(parts) if not parts.is_empty() else "なし"

func _enemy_group_status_text() -> String:
	var lines = []
	var selected = int(_battle().get("selected_enemy_index", 0))
	var enemies = _ensure_array(_battle().get("enemies", []))
	if enemies.is_empty():
		return "HP %d/%d  Block %d" % [int(_battle().get("enemy_hp", 0)), int(_battle().get("enemy_max_hp", 0)), int(_battle().get("enemy_block", 0))]
	for i in range(enemies.size()):
		var enemy_state = _ensure_dict(enemies[i])
		var enemy = _ensure_dict(enemy_state.get("data", {}))
		var marker = ">" if i == selected else " "
		var alive_text = "" if bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0 else " DOWN"
		lines.append("%s [%s] %s HP %d/%d Block %d%s" % [
			marker,
			_enemy_row_label(str(enemy_state.get("row", _enemy_row_for_slot(i, enemies.size())))),
			str(enemy.get("name", "敵")),
			int(enemy_state.get("hp", 0)),
			int(enemy_state.get("max_hp", 0)),
			int(enemy_state.get("block", 0)),
			alive_text
		])
	return "\n".join(lines)

func _battle_hand_summary_line(index: int, card: Dictionary) -> String:
	var cost = int(card.get("cost", -1))
	var cost_text = "X" if cost < 0 else "%dE" % cost
	var lock_text = " [LOCK]" if bool(card.get("locked", false)) else ""
	var text = str(card.get("text", ""))
	if text != "":
		text = " - %s" % text
	return "%d. [%s]%s %s%s" % [
		index + 1,
		cost_text,
		lock_text,
		str(card.get("name", "Card")),
		text
	]

func log_text() -> String:
	var lines = []
	for item in state.log:
		lines.append(_log_line_for_ui(str(item)))
	return "\n".join(lines)

func _log_line_for_ui(raw_line: String) -> String:
	var prefix = ""
	var body = raw_line
	var split_at = raw_line.find(": ")
	if split_at >= 0:
		prefix = raw_line.substr(0, split_at).replace("Loop ", "L").replace(" Day ", " D")
		body = raw_line.substr(split_at + 2)
	var tag = _log_tag_for_ui(body)
	if prefix == "":
		return "[%s] %s" % [tag, body]
	return "%s | [%s] %s" % [prefix, tag, body]

func _log_tag_for_ui(text: String) -> String:
	if _log_text_has_any(text, ["Ending", "終幕", "クリア /", "敗北 /", "白い天井", "沈む前に"]):
		return "結末"
	if _log_text_has_any(text, ["戦開始", "敵の行動", "を使用", "HP -", "Block", "勝利", "敗北", "逃走", "反射", "封鎖", "位相"]):
		return "戦闘"
	if _log_text_has_any(text, ["カード『", "レリック", "報酬", "買った", "削除", "強化", "デッキに加えた", "得た"]):
		return "獲得"
	if _log_text_has_any(text, ["MP ", "逆流値 ", "Touch", "逆流", "歪み", "Base Energy", "最大 HP", "Escape"]):
		return "状態"
	if _log_text_has_any(text, ["イベント:", ":", "選択", "記憶", "読んだ", "読了"]):
		return "選択"
	if _log_text_has_any(text, ["朝になった", "夜が来た", "Day", "Loop", "小休止", "昼寝", "夢日記を閉じた"]):
		return "進行"
	return "ログ"

func _log_text_has_any(text: String, needles: Array) -> bool:
	for needle_variant in needles:
		if text.contains(str(needle_variant)):
			return true
	return false

func narrative_text() -> String:
	match state.phase:
		"event":
			return "%s\n\n%s" % [str(state.current_event.get("title", "イベント")), str(state.current_event.get("text", ""))]
		"day":
			if _is_tutorial_loop():
				return "昼パート。1周目は導線を少し絞っている。Day2 で本棚、Day3 で記録ノートが解禁される。"
			if not _is_tutorial_loop() and state.loop_index >= 2:
				return "昼パート。病室と病棟で 2 回まで行動できる。行動の重複は不可。"
			return "昼パート。固定イベントの後、2回まで行動できる。行動の重複は不可。"
		"shop":
			if not _is_tutorial_loop() and state.loop_index >= 2:
				return "記録ノート。MP を消費してカード6枠、レリック3枠、削除、強化を扱える。"
			return "夢日記の店。MP を消費してカード6枠、レリック3枠、削除、強化を扱える。"
		"night_map":
			return "夜パート。分岐したルートから次のノードを選ぶ。"
		"rest":
			return "小休止。HP 回復、カード削除、カード3択を選べる。"
		"final_choice":
			return "FINAL ノード。『見る』を選べば条件次第で夜明け側の最終ボスへ進む。"
		"battle":
			return _battle_narrative_text()
		"card_reward":
			return "カード報酬。cards.json から提示している。"
		"relic_reward":
			if state.pending_return_phase == "__boss_memory__":
				return "ボスレリック報酬。Day2 / Day4 / Day6 の各プールから抽選された 3択から 1 つ選ぶ。"
			return "レリック報酬。エリート勝利後に 1 つ選んで持ち帰る。"
		"card_delete":
			return "不要なカードを1枚削除する。"
		"card_upgrade":
			return "デッキ内の未強化カードから、強化するカードを選ぶ。"
		"memory_choice":
			var boss_name = str(state.pending_memory_boss.get("name", "記憶"))
			var memory_data = current_memory_choice_data()
			var prompt_lines = _ensure_array(memory_data.get("prompt_lines", []))
			var prompt_text = "\n".join(prompt_lines)
			if prompt_text == "":
				return "%s を倒した後の記憶処理。seal / touch / write を選ぶ。" % boss_name
			return "%s を倒した後の記憶処理。\n\n%s" % [boss_name, prompt_text]
		"ended":
			return "%s\n\n%s" % [state.ending_title, state.ending_text]
		_:
			return state.last_message

func _battle_narrative_text() -> String:
	var battle = _battle()
	var enemy = _ensure_dict(battle.get("enemy", {}))
	var player_status = _status_summary_for_ui("player")
	var enemy_status = _status_summary_for_ui("enemy")
	var special_text = _battle_special_summary()
	return "%s\n種別: %s\n次の敵行動: %s\n\nプレイヤー状態: %s\n敵状態: %s\n特殊: %s\n\n%s" % [
		_enemy_group_status_line(),
		_battle_kind_label(str(battle.get("kind", "battle"))),
		str(battle.get("next_intent", "不明")),
		player_status,
		enemy_status,
		special_text,
		state.last_message
	]

func _open_fixed_day_event_if_any() -> void:
	if _open_fixed_event_if_any("day", "day"):
		return
	state.phase = "day"

func _open_fixed_night_event_if_any() -> bool:
	return _open_fixed_event_if_any("night", "__night_intro__")

func _open_fixed_event_if_any(slot: String, return_phase: String) -> bool:
	var catalog_event = data.fixed_event_for_day_slot(state.day, slot, _content_loop_index(), state.seen_events)
	if not catalog_event.is_empty():
		_open_event(catalog_event, return_phase, false)
		return true
	var event_ids = data.fixed_events_for_day(state.day)
	if slot == "day" and event_ids.size() > 1:
		event_ids = [event_ids[0]]
	elif slot == "night" and event_ids.size() > 1:
		event_ids = [event_ids[1]]
	elif slot == "night":
		event_ids = []
	for event_id_variant in event_ids:
		var event_id = str(event_id_variant)
		if state.seen_events.has(event_id):
			continue
		var event = data.get_event(event_id)
		if _event_is_available(event):
			_open_event(event, return_phase, false)
			return true
	return false

func _open_random_day_event(tag: String) -> void:
	var candidates = []
	var preferred = []
	for event in data.events_for_tag(tag):
		if _event_is_available(event):
			candidates.append(event)
			if not _is_tutorial_loop() and state.loop_index >= 2 and bool(event.get("loop_variant", false)):
				preferred.append(event)
	if not _is_tutorial_loop() and state.loop_index >= 2 and not preferred.is_empty():
		candidates = preferred
	if candidates.is_empty():
		state.log_event("%s に対応する昼イベントが見つからなかった。" % tag)
		_after_day_resolution()
		return
	var event = _ensure_dict(candidates[rng.randi_range(0, candidates.size() - 1)])
	_open_event(event, "day", false)

func _day_entry_event_id(action: String) -> String:
	if not _is_tutorial_loop() and state.loop_index >= 2:
		match action:
			"shop":
				return "ev_loop2_shop_record"
			"book":
				return "ev_loop2_book_dayroom"
	match action:
		"shop":
			return "ev_shop_entry"
		"book":
			return "ev_book_select"
	return ""

func _open_tagged_event_by_id(event_id: String) -> void:
	var event = data.get_event(event_id)
	if event.is_empty():
		state.log_event("イベント %s が見つからない。" % event_id)
		_after_day_resolution()
		return
	_open_event(event, "day", false)

func _perform_nap() -> void:
	var nap = _ensure_dict(data.run_config.get("nap", {}))
	var gain = int(nap.get("base_mp_gain", 4))
	state.mp += gain
	var result_message = "%sした。MP +%d。" % ["休息" if _content_loop_index() >= 2 else "昼寝", gain]
	if rng.randf() <= float(nap.get("dream_chance", 0.25)):
		state.log_event(result_message)
		_open_random_day_event("nap_dream")
	else:
		_after_day_resolution(result_message)

func _perform_book() -> void:
	_open_tagged_event_by_id(_day_entry_event_id("book"))

func choose_book(book_id: String) -> void:
	if state.phase != "event":
		return
	if not ["book_sleep", "book_key", "book_mirror"].has(book_id):
		state.log_event("その本は選べない。")
		return
	if state.completed_books.has(book_id):
		state.log_event("『%s』はこの周回で読み終えている。" % _book_title(book_id))
		state.current_event = {}
		_clear_pending_phase()
		_after_day_resolution()
		return
	state.current_event = {}
	_clear_pending_phase()
	state.current_book_id = book_id
	_read_book(book_id)

func _read_book(book_id: String) -> void:
	if book_id == "":
		_after_day_resolution()
		return
	var progress = int(state.book_progress.get(book_id, 0)) + 1
	state.book_progress[book_id] = progress
	state.current_book_progress = progress
	state.mp += 2
	state.log_event(_book_read_log(book_id, progress))
	if progress >= book_reads_required(book_id):
		_complete_book(book_id)
	_after_day_resolution()

func _complete_book(book_id: String) -> void:
	if not state.completed_books.has(book_id):
		state.completed_books.append(book_id)
	match book_id:
		"book_sleep":
			state.mp += 10
			_change_distortion(-1, "『睡眠と夢』を読み終えた。")
			_add_card_to_deck("mem_morning_breath", 1)
			_add_flag("run_book_sleep_complete")
		"book_key":
			state.mp += 15
			_add_card_to_deck("mem_returning_key", 1)
			_add_flag("run_book_key_complete")
			_add_flag("run_truth_key_read")
		"book_mirror":
			state.mp += 12
			_change_distortion(1, "『鏡の章』を読み終えた。")
			_add_card_to_deck("mem_unwounded_world", 1)
			_add_flag("run_book_mirror_complete")
			_add_flag("run_mirror_read")
	var book = data.get_book(book_id)
	var relic_id = str(book.get("completion_relic_id", ""))
	if relic_id != "":
		_grant_relic(relic_id)
		var relic = data.get_relic(relic_id)
		state.log_event("『%s』読了！\n専用レリック『%s』を獲得：%s\n%s" % [
			_book_title(book_id),
			str(relic.get("name", relic_id)),
			str(relic.get("desc", "小さな加護を得た。")),
			str(book.get("complete_effect_summary", ""))
		])
	if state.completed_books.has("book_sleep") and state.completed_books.has("book_key") and state.completed_books.has("book_mirror") and not bool(state.flags.get("run_all_books_complete_hint", false)):
		state.flags["run_all_books_complete_hint"] = true
		state.log_event("三枚の栞が、逆向きにページをめくっている。")
	state.current_book_id = ""
	state.current_book_progress = 0
	state.book_progress[book_id] = book_reads_required(book_id)

func _event_is_book_selection(event: Dictionary) -> bool:
	return str(event.get("id", "")) == "ev_book_select" or str(event.get("id", "")) == "ev_loop2_book_dayroom"

func _book_id_from_choice(choice: Dictionary) -> String:
	for effect_variant in _ensure_array(choice.get("effects", [])):
		var effect = _ensure_dict(effect_variant)
		if str(effect.get("op", "")) == "flag_add":
			var flag_id = str(effect.get("flag_id", ""))
			if ["book_sleep", "book_key", "book_mirror"].has(flag_id):
				return flag_id
	return ""

func _book_title(book_id: String) -> String:
	var book = data.get_book(book_id)
	if not book.is_empty():
		return str(book.get("title", book_id))
	match book_id:
		"book_sleep":
			return "睡眠と夢"
		"book_key":
			return "鍵と境界"
		"book_mirror":
			return "鏡の章"
	return book_id

func book_reads_required(book_id: String) -> int:
	return maxi(1, _ensure_array(data.get_book(book_id).get("reads", [])).size())

func _book_read_log(book_id: String, progress: int) -> String:
	var title = _book_title(book_id)
	var book = data.get_book(book_id)
	var reads_required = book_reads_required(book_id)
	var lines = ["『%s』を読んだ。%d/%d。" % [title, mini(reads_required, progress), reads_required]]
	var reads = _ensure_array(book.get("reads", []))
	var read_lines = []
	if progress >= 1 and progress <= reads.size():
		read_lines = _ensure_array(reads[progress - 1])
	for line_variant in read_lines:
		var line = str(line_variant)
		if line != "":
			lines.append(line)
	var effect_summary = str(book.get("complete_effect_summary" if progress >= reads_required else "read_effect_summary", "効果：MP +2"))
	if effect_summary != "":
		lines.append(effect_summary)
	return "\n".join(lines)

func _after_day_resolution(result_message: String = "") -> void:
	state.phase = "day"
	if state.day_actions_left <= 0:
		if result_message != "":
			state.log_event(result_message)
		_start_night()
	else:
		var remaining_message = "昼の残り行動は %d。" % state.day_actions_left
		state.log_event("%s\n%s" % [result_message, remaining_message] if result_message != "" else remaining_message)

func _start_night() -> void:
	if _open_fixed_night_event_if_any():
		return
	_open_night_map()

func _open_night_map() -> void:
	state.phase = "night_map"
	var repeat_route_mp = _apply_repeat_run_route_credit()
	state.night_nodes = _build_night_nodes()
	state.night_frontier = []
	_set_night_frontier(_initial_night_frontier())
	_apply_night_prep_buffs()
	var night_message = "夜が来た。夢のダンジョンへ潜る。"
	if repeat_route_mp > 0:
		night_message += "\n周回短縮：既知の戦闘を迂回し、MP +%d。" % repeat_route_mp
	state.log_event(night_message)

func _start_new_day() -> void:
	state.phase = "day"
	state.hp = state.max_hp
	state.day_actions_left = 2
	state.day_actions_used = []
	state.day_action_cancel_snapshot = {}
	state.shop_card_offers = []
	state.shop_relic_offers = []
	state.night_nodes = []
	state.night_frontier = []
	state.current_node_index = 0
	state.battle = {}
	_open_fixed_day_event_if_any()

func _build_night_nodes() -> Array:
	var nodes = []
	var columns = []
	var tokens = night_template_tokens(state.day)
	var route_total = tokens.size() - 1 if not tokens.is_empty() and str(tokens.back()) == "CHEST" else tokens.size()
	for depth in range(tokens.size()):
		var token = str(tokens[depth])
		var column = []
		var blueprints = _night_column_blueprints(token, depth, route_total)
		if _is_tutorial_loop() and state.day == 1 and depth < 2:
			blueprints = [{
				"kind": "combat",
				"label": "戦闘・基本" if depth == 0 else "戦闘・隊列",
				"short": "C",
				"encounter_template_id": "tutorial_day1_basic" if depth == 0 else "tutorial_day1_formation",
				"tutorial_step": depth + 1
			}]
		for blueprint_variant in blueprints:
			var blueprint = _ensure_dict(blueprint_variant)
			var node = {
				"id": "d%d_n%d" % [depth, column.size()],
				"token": str(blueprint.get("short", token)),
				"kind": str(blueprint.get("kind", "event")),
				"label": str(blueprint.get("label", token)),
				"depth": depth,
				"lane": column.size(),
				"base_token": token,
				"next": [],
				"prev": [],
				"available": false,
				"visited": false,
				"cleared": false
			}
			if blueprint.has("encounter_template_id"):
				node["encounter_template_id"] = str(blueprint.get("encounter_template_id", ""))
				node["tutorial_step"] = int(blueprint.get("tutorial_step", 0))
			nodes.append(node)
			column.append(nodes.size() - 1)
		columns.append(column)
	_connect_night_columns(nodes, columns)
	return nodes

func night_template_tokens(day: int = -1) -> Array:
	var resolved_day = state.day if day <= 0 and state != null else day
	var tokens = _ensure_array(data.night_template_for_day(resolved_day)).duplicate()
	if state != null and not _is_tutorial_loop() and state.loop_index == 2:
		tokens = _extended_night_tokens(tokens)
	elif state != null and not _is_tutorial_loop() and state.loop_index >= 3:
		tokens = _repeat_run_night_tokens(tokens)
	if [1, 3, 5].has(resolved_day):
		tokens.append("CHEST")
	return tokens

func _night_column_blueprints(token: String, depth: int, total: int) -> Array:
	match token:
		"C":
			var combat_column = [_night_blueprint("combat", "戦闘", "C")]
			if depth == 0:
				combat_column.append(_night_blueprint("event", "夜イベント", "?"))
			elif depth >= total - 2:
				combat_column.append(_night_blueprint("rest", "小休止", "R"))
			elif depth % 2 == 0:
				combat_column.append(_night_blueprint("combat", "戦闘", "C"))
				combat_column.append(_night_blueprint("event", "夜イベント", "?"))
			else:
				combat_column.append(_night_blueprint("combat", "戦闘", "C"))
			return combat_column
		"?":
			var question_column = [
				_night_blueprint("event", "夜イベント", "?"),
				_night_blueprint("rest", "小休止", "R")
			]
			if depth > 0 and depth < total - 2:
				question_column.append(_night_blueprint("combat", "戦闘", "C"))
			return question_column
		"E?":
			var elite_column = [
				_night_blueprint("elite", "エリート", "E"),
				_night_blueprint("combat", "戦闘", "C")
			]
			if depth >= total - 2:
				elite_column.append(_night_blueprint("rest", "小休止", "R"))
			else:
				elite_column.append(_night_blueprint("event", "夜イベント", "?"))
			return elite_column
		"REST", "R":
			return [
				_night_blueprint("rest", "小休止", "R"),
				_night_blueprint("event", "夜イベント", "?")
			]
		"BOSS":
			return [_night_blueprint("boss", "ボス", "BOSS")]
		"FINAL":
			return [_night_blueprint("final", "最終扉", "FINAL")]
		"CHEST":
			return [_night_blueprint("treasure", "宝箱", "CHEST")]
		_:
			return [_night_blueprint("event", "夜イベント", token)]

func _night_blueprint(kind: String, label: String, short_label: String) -> Dictionary:
	return {"kind": kind, "label": label, "short": short_label}

func _open_question_positive_bonus(event: Dictionary) -> bool:
	if bool(event.get("relic_positive_bonus", false)):
		return false
	if state.pending_return_phase != "night_map" or not state.pending_advance_node:
		return false
	if _relic_bonus_total("question_bonus_positive_choices") <= 0 or not _current_night_node_is_question():
		return false
	var bonus_choices = []
	for choice_variant in _ensure_array(event.get("choices", [])):
		var choice = _ensure_dict(choice_variant)
		var positive_effects = _positive_event_effects(_ensure_array(choice.get("effects", [])))
		if positive_effects.is_empty():
			continue
		bonus_choices.append({
			"id": "%s_bonus" % str(choice.get("id", "choice")),
			"label": str(choice.get("label", "選択")),
			"effects": positive_effects
		})
	if bonus_choices.is_empty():
		return false
	state.current_event = {
		"id": "%s_relic_bonus" % str(event.get("id", "night_event")),
		"title": "%s・余韻" % str(event.get("title", "夜イベント")),
		"text": "虚夢のペンダントが、良い結果だけをもう一度映した。",
		"choices": bonus_choices,
		"relic_positive_bonus": true
	}
	state.phase = "event"
	return true

func _current_night_node_is_question() -> bool:
	if state.current_node_index < 0 or state.current_node_index >= state.night_nodes.size():
		return false
	return str(_ensure_dict(state.night_nodes[state.current_node_index]).get("base_token", "")) == "?"

func _positive_event_effects(effects: Array) -> Array:
	var result = []
	for effect_variant in effects:
		var effect = _ensure_dict(effect_variant)
		if _is_positive_event_effect(effect):
			result.append(effect.duplicate(true))
	return result

func _is_positive_event_effect(effect: Dictionary) -> bool:
	match str(effect.get("op", "")):
		"hp_heal", "mp_add", "st_sub":
			return int(effect.get("amount", 0)) > 0
		"card_add":
			var card = data.get_card(str(effect.get("card_id", "")))
			return not card.is_empty() and str(card.get("type", "")) != "curse" and str(card.get("rarity", "")) != "curse"
		"card_upgrade":
			return int(effect.get("count", 1)) > 0
		"buff_add":
			return str(effect.get("buff_id", "")) != "" and int(effect.get("turns", 1)) > 0
		_:
			return false

func _extended_night_tokens(tokens: Array) -> Array:
	var result = _ensure_array(tokens).duplicate()
	if result.size() < 2:
		return result
	var insert_index = result.size() - 1
	for i in range(result.size()):
		var token = str(result[i])
		if token == "REST" or token == "R":
			insert_index = i
			break
	result.insert(insert_index, "?")
	return result

func _repeat_run_night_tokens(tokens: Array) -> Array:
	var result = _ensure_array(tokens).duplicate()
	# Keep the opening pressure and every elite/boss/final gate. Only remove the
	# latest repeated common-combat column, at most once per night.
	for index in range(result.size() - 2, 0, -1):
		if str(result[index]) == "C":
			result.remove_at(index)
			break
	return result

func _apply_repeat_run_route_credit() -> int:
	if state == null or _is_tutorial_loop() or state.loop_index < 3:
		return 0
	var flag_id = "repeat_route_credit_day_%d" % state.day
	if bool(state.flags.get(flag_id, false)):
		return 0
	state.flags[flag_id] = true
	var base_tokens = _ensure_array(data.night_template_for_day(state.day))
	var compact_tokens = _repeat_run_night_tokens(base_tokens)
	var skipped_common_count = 0
	for token_variant in base_tokens:
		if str(token_variant) == "C":
			skipped_common_count += 1
	for token_variant in compact_tokens:
		if str(token_variant) == "C":
			skipped_common_count -= 1
	var mp_credit = maxi(0, skipped_common_count) * 3
	state.mp += mp_credit
	return mp_credit

func _connect_night_columns(nodes: Array, columns: Array) -> void:
	for depth in range(columns.size() - 1):
		var current_column = _ensure_array(columns[depth])
		var next_column = _ensure_array(columns[depth + 1])
		if current_column.is_empty() or next_column.is_empty():
			continue
		for lane in range(current_column.size()):
			var node_index = int(current_column[lane])
			var node = _ensure_dict(nodes[node_index]).duplicate(true)
			var next_indices = []
			for target_lane_variant in _lane_targets(lane, current_column.size(), next_column.size(), depth):
				var target_lane = int(target_lane_variant)
				if target_lane < 0 or target_lane >= next_column.size():
					continue
				var target_index = int(next_column[target_lane])
				if next_indices.has(target_index):
					continue
				next_indices.append(target_index)
				var target_node = _ensure_dict(nodes[target_index]).duplicate(true)
				var prev_list = _ensure_array(target_node.get("prev", []))
				if not prev_list.has(node_index):
					prev_list.append(node_index)
				target_node["prev"] = prev_list
				nodes[target_index] = target_node
			node["next"] = next_indices
			nodes[node_index] = node

func _lane_targets(lane: int, from_count: int, to_count: int, depth: int = 0) -> Array:
	if to_count <= 0:
		return []
	if from_count <= 1:
		var all_targets = []
		for next_lane in range(to_count):
			all_targets.append(next_lane)
		return all_targets
	if to_count == 1:
		return [0]

	# Build a sparse layered graph: every node has an entrance and an exit, but
	# adjacent multi-lane columns are never fully connected. The deterministic
	# offset keeps saved maps stable when their edges are reconstructed.
	var route_seed = (state.day if state != null else 1) * 31 + depth * 17 + from_count * 7 + to_count * 11
	var targets_by_lane = []
	for _source_lane in range(from_count):
		targets_by_lane.append([])
	if from_count <= to_count:
		var source_offset = posmod(route_seed, from_count)
		for target_lane in range(to_count):
			var source_lane = posmod(target_lane + source_offset, from_count)
			targets_by_lane[source_lane].append(target_lane)
	else:
		var target_offset = posmod(route_seed, to_count)
		for source_lane in range(from_count):
			targets_by_lane[source_lane].append(posmod(source_lane + target_offset, to_count))

	# Add one controlled branch per transition. This creates route choices and
	# merges without restoring the old all-to-all connectivity.
	if from_count * to_count > maxi(from_count, to_count):
		var smallest_target_count = to_count + 1
		for source_lane in range(from_count):
			smallest_target_count = mini(smallest_target_count, _ensure_array(targets_by_lane[source_lane]).size())
		for source_step in range(from_count):
			var source_lane = posmod(route_seed + source_step, from_count)
			var source_targets = _ensure_array(targets_by_lane[source_lane])
			if source_targets.size() != smallest_target_count or source_targets.size() >= to_count:
				continue
			for target_step in range(to_count):
				var target_lane = posmod(route_seed + source_lane + target_step, to_count)
				if not source_targets.has(target_lane):
					source_targets.append(target_lane)
					targets_by_lane[source_lane] = source_targets
					break
			break

	var targets = _ensure_array(targets_by_lane[lane]).duplicate()
	targets.sort()
	return targets

func _initial_night_frontier() -> Array:
	var result = []
	for i in range(state.night_nodes.size()):
		var node = _ensure_dict(state.night_nodes[i])
		if int(node.get("depth", i)) == 0:
			result.append(i)
	return result

func _set_night_frontier(indices: Array) -> void:
	var frontier = []
	var seen = {}
	for i in range(state.night_nodes.size()):
		var node = _ensure_dict(state.night_nodes[i]).duplicate(true)
		node["available"] = false
		state.night_nodes[i] = node
	for index_variant in indices:
		var index = int(index_variant)
		if index < 0 or index >= state.night_nodes.size() or seen.has(index):
			continue
		var node = _ensure_dict(state.night_nodes[index]).duplicate(true)
		if bool(node.get("cleared", false)):
			continue
		node["available"] = true
		state.night_nodes[index] = node
		frontier.append(index)
		seen[index] = true
	frontier.sort()
	state.night_frontier = frontier
	state.current_node_index = frontier[0] if not frontier.is_empty() else -1

func _available_night_node_indices() -> Array:
	var result = []
	var seen = {}
	for index_variant in _ensure_array(state.night_frontier):
		var index = int(index_variant)
		if index >= 0 and index < state.night_nodes.size() and not seen.has(index):
			result.append(index)
			seen[index] = true
	if result.is_empty():
		for i in range(state.night_nodes.size()):
			var node = _ensure_dict(state.night_nodes[i])
			if bool(node.get("available", false)) and not seen.has(i):
				result.append(i)
				seen[i] = true
	if result.is_empty() and state.current_node_index >= 0 and state.current_node_index < state.night_nodes.size():
		result.append(state.current_node_index)
	return result

func _claim_night_node(index: int) -> void:
	state.current_node_index = index
	state.night_frontier = []
	var node = _ensure_dict(state.night_nodes[index]).duplicate(true)
	node["visited"] = true
	node["available"] = false
	state.night_nodes[index] = node

func _open_random_night_event() -> void:
	var events = []
	for event in data.random_night_events():
		if _event_is_available(event):
			events.append(event)
	if events.is_empty():
		state.log_event("夜イベント候補が無い。")
		_advance_after_node()
		return
	var event = _ensure_dict(events[rng.randi_range(0, events.size() - 1)])
	_open_event(event, "night_map", true)

func _open_event(event: Dictionary, return_phase: String, advance_node: bool) -> void:
	var event_id = str(event.get("id", ""))
	var seen_before = event_id != "" and seen_event_ids.has(event_id)
	if event_id != "":
		state.seen_events[event_id] = true
		if not seen_event_ids.has(event_id):
			seen_event_ids.append(event_id)
	state.phase = "event"
	state.current_event = event.duplicate(true)
	state.current_event["_seen_before"] = seen_before
	state.pending_return_phase = return_phase
	state.pending_advance_node = advance_node

func _start_battle(kind: String, enemy: Dictionary) -> void:
	if enemy.is_empty():
		state.log_event("敵データが見つからない。")
		_handle_defeat("空白")
		return
	var max_hp = maxi(1, int(round(float(int(enemy.get("max_hp", 40))) * _tutorial_enemy_hp_multiplier(kind))))
	var enemies = [_make_enemy_state(enemy.duplicate(true), max_hp, 1, "front", "center")]
	_start_battle_with_enemies(kind, enemies)

func _start_encounter_for_kind(kind: String, template_id: String = "") -> void:
	var enemies = _build_battle_enemies_from_template(kind, template_id)
	if enemies.is_empty():
		_start_battle(kind, _pick_enemy_for_kind(kind))
		return
	var resolved_template_id = str(_ensure_dict(enemies[0]).get("encounter_template_id", ""))
	_start_battle_with_enemies(kind, enemies, resolved_template_id)

func _start_battle_with_enemies(kind: String, enemies: Array, template_id: String = "") -> void:
	state.run_battle_count += 1
	state.run_battle_kinds[kind] = int(state.run_battle_kinds.get(kind, 0)) + 1
	var primary = _ensure_dict(enemies[0])
	var leader = primary
	for enemy_state_variant in enemies:
		var enemy_state = _ensure_dict(enemy_state_variant)
		if bool(enemy_state.get("is_encounter_leader", false)):
			leader = enemy_state
			break
	state.battle = {
		"kind": kind,
		"encounter_template_id": template_id if template_id != "" else str(primary.get("encounter_template_id", "")),
		"enemies": enemies,
		"enemy_attack_multiplier": _enemy_attack_multiplier_for_group(enemies, kind),
		"selected_enemy_index": 0,
		"enemy": _ensure_dict(primary.get("data", {})).duplicate(true),
		"encounter_leader": _ensure_dict(leader.get("data", {})).duplicate(true),
		"enemy_max_hp": int(primary.get("max_hp", 0)),
		"enemy_hp": int(primary.get("hp", 0)),
		"enemy_block": int(primary.get("block", 0)),
		"enemy_statuses": _ensure_dict(primary.get("statuses", {})).duplicate(true),
		"enemy_buffs": _ensure_dict(primary.get("buffs", {})).duplicate(true),
		"enemy_pattern_index": int(primary.get("pattern_index", 0)),
		"enemy_phase_index": int(primary.get("phase_index", 0)),
		"player_block": 0,
		"block_absorb_serial": 0,
		"last_block_absorb_side": "",
		"last_block_absorb_enemy_index": -1,
		"hp_damage_serial": 0,
		"last_hp_damage_side": "",
		"last_hp_damage_enemy_index": -1,
		"enemy_attack_effect_serial": 0,
		"pending_enemy_attack_effects": [],
		"player_statuses": {},
		"player_buffs": {},
		"draw_pile": _shuffled_battle_deck(),
		"discard_pile": [],
		"hand": [],
		"exhaust_pile": [],
		"energy": 0,
		"turn": 1,
		"played_this_turn": 0,
		"attacks_played_this_turn": 0,
		"skills_played_this_turn": 0,
		"active_powers": [],
		"power_turn_flags": {},
		"carried_energy": 0,
		"turn_player_damage": 0,
		"player_damage_history": [],
		"special_cycle_turns": 0,
		"after_combat_effects": [],
		"corridor_loop_active": false,
		"corridor_section_index": 0,
		"lock_unlock_tiers_used": 0,
		"damage_in_window": 0,
		"window_turns": 0,
		"next_intent": "",
		"phase_name": "",
		"first_hit_reduction_used": false
	}
	state.phase = "battle"
	_apply_battle_start_effects()
	_apply_pending_enemy_warp_to_battle(_consume_pending_enemy_warp())
	_sync_enemy_phase(true)
	_prime_battle_special_state()
	_begin_player_turn(true)
	if template_id == "tutorial_day1_basic":
		state.battle["tutorial_step"] = 1
	elif template_id == "tutorial_day1_formation":
		state.battle["tutorial_step"] = 2
		_set_tutorial_opening_hand(["atk_line_cut", "def_defend", "atk_strike", "skl_breath", "atk_heavy_strike"])
	_resolve_pending_backflows()
	state.log_event("%s 戦開始。" % _enemy_group_name())
	_update_enemy_intent()

func _build_battle_enemies(kind: String, primary_enemy: Dictionary) -> Array:
	var template_enemies = _build_battle_enemies_from_template(kind)
	if not template_enemies.is_empty():
		return template_enemies
	var result = []
	var enemy_pool = [primary_enemy.duplicate(true)]
	if kind == "common":
		var count = 1
		var roll = rng.randf()
		if roll >= 0.88:
			count = 3
		elif roll >= 0.55:
			count = 2
		while enemy_pool.size() < count and not data.common_enemies.is_empty():
			enemy_pool.append(_ensure_dict(data.common_enemies[rng.randi_range(0, data.common_enemies.size() - 1)]).duplicate(true))
	elif kind == "elite" and rng.randf() >= 0.65 and not data.common_enemies.is_empty():
		enemy_pool.append(_ensure_dict(data.common_enemies[rng.randi_range(0, data.common_enemies.size() - 1)]).duplicate(true))
	var visible_count = mini(3, enemy_pool.size())
	var hp_mul = _tutorial_enemy_hp_multiplier(kind) * _enemy_count_hp_multiplier(visible_count, kind)
	for i in range(visible_count):
		var enemy = _ensure_dict(enemy_pool[i]).duplicate(true)
		var max_hp = maxi(1, int(round(float(int(enemy.get("max_hp", 40))) * hp_mul)))
		var row = _enemy_row_for_slot(i, visible_count)
		var slot_index = _enemy_slot_index_for_legacy_position(i, visible_count)
		var column = _enemy_column_for_slot(slot_index)
		result.append(_make_enemy_state(enemy, max_hp, slot_index, row, column))
	return result

func _build_battle_enemies_from_template(kind: String, template_id: String = "", combatant_overrides: Dictionary = {}) -> Array:
	if template_id in ["tutorial_day1_basic", "tutorial_day1_formation"]:
		return _build_tutorial_day1_enemies(template_id)
	var template = data.get_encounter_template(template_id) if template_id != "" else {}
	if template.is_empty():
		var templates = _ensure_array(data.encounter_templates_by_kind.get(kind, []))
		if templates.is_empty():
			return []
		var available_templates = []
		for template_variant in templates:
			var candidate = _ensure_dict(template_variant)
			if _encounter_template_is_available(candidate):
				available_templates.append(candidate)
		if available_templates.is_empty():
			available_templates = templates
		template = _weighted_template_choice(available_templates)
	var slots = _ensure_array(template.get("slots", []))
	if slots.is_empty():
		return []
	var hp_mul = _tutorial_enemy_hp_multiplier(kind) * float(template.get("hp_multiplier", 1.0)) * _encounter_progress_hp_multiplier(kind)
	var result = []
	for slot_variant in slots:
		if result.size() >= 5:
			break
		var slot = _ensure_dict(slot_variant)
		var combatant_id = str(slot.get("enemy_id", ""))
		var enemy = _ensure_dict(combatant_overrides.get(combatant_id, {})).duplicate(true)
		if enemy.is_empty():
			enemy = data.get_combatant(combatant_id)
		if enemy.is_empty():
			continue
		var requested_row = str(slot.get("row", "front"))
		var row = "back" if requested_row == "back" else "front"
		var slot_index = result.size()
		var column = _enemy_column_for_slot(slot_index)
		var slot_hp_mul = maxf(0.01, float(slot.get("hp_multiplier", 1.0)))
		var max_hp = maxi(1, int(round(float(int(enemy.get("max_hp", 40))) * hp_mul * slot_hp_mul)))
		var enemy_state = _make_enemy_state(enemy, max_hp, slot_index, row, column)
		enemy_state["is_encounter_leader"] = bool(slot.get("leader", false))
		enemy_state["encounter_template_id"] = str(template.get("id", ""))
		enemy_state["encounter_attack_multiplier"] = float(template.get("attack_multiplier", 1.0)) * _encounter_progress_attack_multiplier(kind)
		result.append(enemy_state)
	if result.is_empty():
		return []
	_layout_enemy_states(result)
	result.sort_custom(func(a, b): return int(_ensure_dict(a).get("slot_index", 0)) < int(_ensure_dict(b).get("slot_index", 0)))
	return result

func _build_tutorial_day1_enemies(template_id: String) -> Array:
	var specs = [
		{"enemy_id": "enm_small_shadow", "row": "front", "leader": true}
	]
	var hp_multiplier = 0.52
	var attack_multiplier = 0.62
	if template_id == "tutorial_day1_formation":
		specs = [
			{"enemy_id": "enm_paper_doll", "row": "front", "leader": true},
			{"enemy_id": "enm_small_shadow", "row": "front", "leader": false},
			{"enemy_id": "enm_whisper", "row": "back", "leader": false}
		]
		hp_multiplier = 0.36
		attack_multiplier = 0.50
	var result = []
	for spec_variant in specs:
		var spec = _ensure_dict(spec_variant)
		var enemy = data.get_combatant(str(spec.get("enemy_id", "")))
		if enemy.is_empty():
			continue
		var max_hp = maxi(1, int(round(float(int(enemy.get("max_hp", 40))) * hp_multiplier)))
		var enemy_state = _make_enemy_state(enemy, max_hp, result.size(), str(spec.get("row", "front")), "center")
		enemy_state["is_encounter_leader"] = bool(spec.get("leader", false))
		enemy_state["encounter_template_id"] = template_id
		enemy_state["encounter_attack_multiplier"] = attack_multiplier
		result.append(enemy_state)
	_layout_enemy_states(result)
	result.sort_custom(func(a, b): return int(_ensure_dict(a).get("slot_index", 0)) < int(_ensure_dict(b).get("slot_index", 0)))
	return result

func _set_tutorial_opening_hand(card_ids: Array) -> void:
	var battle = _battle()
	var pool = _ensure_array(battle.get("hand", [])).duplicate(true)
	pool.append_array(_ensure_array(battle.get("draw_pile", [])).duplicate(true))
	var fixed_hand = []
	for card_id_variant in card_ids:
		var card_id = str(card_id_variant)
		for index in range(pool.size()):
			var card = _ensure_dict(pool[index])
			if str(card.get("base_id", card.get("id", ""))) != card_id:
				continue
			fixed_hand.append(card)
			pool.remove_at(index)
			break
	battle["hand"] = fixed_hand
	battle["draw_pile"] = pool

func _layout_enemy_states(enemies: Array) -> void:
	var front_states = []
	var back_states = []
	for enemy_state_variant in enemies:
		var enemy_state = _ensure_dict(enemy_state_variant)
		if str(enemy_state.get("row", "front")) == "back":
			back_states.append(enemy_state)
		else:
			front_states.append(enemy_state)
	while front_states.size() > 3 and back_states.size() < 2:
		back_states.push_front(front_states.pop_back())
	while back_states.size() > 2 and front_states.size() < 3:
		front_states.append(back_states.pop_front())
	var front_slots = [1] if front_states.size() == 1 else ([0, 2] if front_states.size() == 2 else [0, 1, 2])
	for i in range(mini(3, front_states.size())):
		_set_enemy_formation_position(front_states[i], int(front_slots[i]), "front")
	for i in range(mini(2, back_states.size())):
		_set_enemy_formation_position(back_states[i], 3 + i, "back")

func _set_enemy_formation_position(enemy_state: Dictionary, slot_index: int, row: String) -> void:
	enemy_state["slot_index"] = _sanitize_enemy_slot_index(slot_index)
	enemy_state["row"] = _sanitize_enemy_row(row)
	enemy_state["column"] = _enemy_column_for_slot(slot_index)
	enemy_state["row_label"] = _enemy_row_label(row)

func _weighted_template_choice(templates: Array) -> Dictionary:
	var total = 0.0
	for template_variant in templates:
		total += maxf(0.0, float(_ensure_dict(template_variant).get("weight", 1.0)))
	if total <= 0.0:
		return _ensure_dict(templates[0]).duplicate(true)
	var roll = rng.randf_range(0.0, total)
	for template_variant in templates:
		var template = _ensure_dict(template_variant)
		roll -= maxf(0.0, float(template.get("weight", 1.0)))
		if roll <= 0.0:
			return template.duplicate(true)
	return _ensure_dict(templates[0]).duplicate(true)

func _encounter_template_is_available(template: Dictionary) -> bool:
	var gate = _ensure_dict(data.encounter_template_gates.get(str(template.get("id", "")), {}))
	var allowed_days = _ensure_array(gate.get("days", []))
	if not allowed_days.is_empty():
		var day_allowed = false
		for day_variant in allowed_days:
			if int(day_variant) == state.day:
				day_allowed = true
				break
		if not day_allowed:
			return false
	if state.day < int(gate.get("min_day", 1)):
		return false
	var power_count = 0
	for card_variant in state.deck:
		if str(_ensure_dict(card_variant).get("type", "")) == "power":
			power_count += 1
	return power_count >= int(gate.get("min_power_cards", 0))

func _make_enemy_state(enemy: Dictionary, max_hp: int, slot_index: int, row: String, column: String) -> Dictionary:
	return {
		"data": enemy.duplicate(true),
		"slot_index": _sanitize_enemy_slot_index(slot_index),
		"row": _sanitize_enemy_row(row),
		"column": _sanitize_enemy_column(column),
		"row_label": _enemy_row_label(_sanitize_enemy_row(row)),
		"max_hp": max_hp,
		"hp": max_hp,
		"block": 0,
		"statuses": {},
		"buffs": {},
		"pattern_index": 0,
		"phase_index": 0,
		"next_intent": "",
		"next_intent_type": "special",
		"phase_name": "",
		"alive": true,
		"guarding": bool(enemy.get("guarding", false)),
		"taunt": bool(enemy.get("taunt", false))
	}

func _enemy_count_hp_multiplier(count: int, kind: String) -> float:
	if kind == "boss" or kind == "final":
		return 1.0
	match count:
		2:
			return 0.58
		3:
			return 0.42
		4:
			return 0.34
		5:
			return 0.29
		_:
			return 1.0

func _encounter_progress_hp_multiplier(kind: String) -> float:
	if not ["common", "elite"].has(kind):
		return 1.0
	if state.day >= 6:
		return 1.15 if kind == "common" else 1.18
	if state.day >= 5:
		return 1.08 if kind == "common" else 1.10
	if state.day >= 3:
		return 1.03 if kind == "common" else 1.04
	return 1.0

func _encounter_progress_attack_multiplier(kind: String) -> float:
	if not ["common", "elite"].has(kind):
		return 1.0
	if state.day >= 6:
		return 1.0 if kind == "common" else 1.02
	if state.day >= 5:
		return 0.90 if kind == "common" else 0.92
	if state.day >= 3:
		return 1.05
	return 1.0

func _enemy_attack_multiplier_for_group(enemies: Array, kind: String) -> float:
	if kind == "boss":
		return _boss_progress_attack_multiplier() * _template_attack_multiplier_for_group(enemies)
	if kind == "final":
		var final_multiplier = 0.75
		if not enemies.is_empty():
			var final_id = str(_ensure_dict(_ensure_dict(_encounter_leader_state(enemies)).get("data", {})).get("id", ""))
			if final_id == "boss7_fiction_world":
				final_multiplier = 1.15
			elif final_id == "boss7_normal_self":
				final_multiplier = 0.9
		return final_multiplier * _template_attack_multiplier_for_group(enemies)
	for enemy_state_variant in enemies:
		var enemy_state = _ensure_dict(enemy_state_variant)
		if enemy_state.has("encounter_attack_multiplier"):
			return float(enemy_state.get("encounter_attack_multiplier", 1.0))
	return _enemy_count_attack_multiplier(enemies.size(), kind)

func _template_attack_multiplier_for_group(enemies: Array) -> float:
	for enemy_state_variant in enemies:
		var enemy_state = _ensure_dict(enemy_state_variant)
		if enemy_state.has("encounter_attack_multiplier"):
			return float(enemy_state.get("encounter_attack_multiplier", 1.0))
	return 1.0

func _encounter_leader_state(enemies: Array) -> Dictionary:
	for enemy_state_variant in enemies:
		var enemy_state = _ensure_dict(enemy_state_variant)
		if bool(enemy_state.get("is_encounter_leader", false)):
			return enemy_state
	return _ensure_dict(enemies[0]) if not enemies.is_empty() else {}

func _enemy_count_attack_multiplier(count: int, kind: String) -> float:
	if kind == "boss" or kind == "final":
		return 1.0
	match count:
		2:
			return 0.75
		3:
			return 0.55
		4:
			return 0.42
		5:
			return 0.36
		_:
			return 1.0

func _boss_progress_attack_multiplier() -> float:
	if state.day >= 6:
		return 0.95
	if state.day >= 4:
		return 0.82
	if state.day >= 2:
		return 0.65
	return 1.0

func _enemy_row_for_slot(index: int, count: int) -> String:
	if count <= 3:
		return "front"
	return "front" if index < 3 else "back"

func _enemy_slot_index_for_legacy_position(index: int, count: int) -> int:
	match count:
		1:
			return 1
		2:
			return 0 if index == 0 else 2
		_:
			return clampi(index, 0, 4)

func _enemy_row_for_slot_index(slot_index: int) -> String:
	match _sanitize_enemy_slot_index(slot_index):
		0, 1, 2:
			return "front"
		_:
			return "back"

func _enemy_column_for_slot(slot_index: int) -> String:
	match _sanitize_enemy_slot_index(slot_index):
		0, 3:
			return "left"
		1:
			return "center"
		_:
			return "right"

func _sanitize_enemy_slot_index(slot_index: int) -> int:
	return clampi(slot_index, 0, 4)

func _sanitize_enemy_row(row: String) -> String:
	return row if ["front", "back"].has(row) else "front"

func _sanitize_enemy_column(column: String) -> String:
	return column if ["left", "center", "right"].has(column) else "center"

func _enemy_row_label(row: String) -> String:
	match row:
		"front":
			return "前列"
		"back":
			return "後列"
		_:
			return "前列"

func _enemy_group_attack_multiplier() -> float:
	if _battle().has("enemy_attack_multiplier"):
		return float(_battle().get("enemy_attack_multiplier", 1.0))
	match _living_enemy_indices().size():
		2:
			return 0.85
		3:
			return 0.70
		_:
			return 1.0

func _apply_battle_start_effects() -> void:
	for card_variant in state.deck:
		var card = _ensure_dict(card_variant)
		for effect in _ensure_array(card.get("battle_start_effects", [])):
			_apply_battle_effect(_ensure_dict(effect), "player", "enemy", card)
	_apply_relic_battle_start_effects()

func _begin_player_turn(is_first_turn: bool = false) -> void:
	var battle = _battle()
	battle["player_block"] = 0
	battle["played_this_turn"] = 0
	battle["attacks_played_this_turn"] = 0
	battle["skills_played_this_turn"] = 0
	battle["power_turn_flags"] = {}
	battle["turn_player_damage"] = 0
	battle["lock_unlock_tiers_used"] = 0
	battle["first_hit_reduction_used"] = false
	_expire_start_of_player_turn_buffs()
	if is_first_turn:
		var start_block = _relic_bonus_total("battle_start_block_add")
		if state.first_battle_block_bonus > 0:
			start_block += state.first_battle_block_bonus
			state.first_battle_block_bonus = 0
		if start_block > 0:
			battle["player_block"] = start_block
			state.log_event("戦闘開始時の備えで Block +%d。" % start_block)
	_handle_player_turn_start_specials()
	var energy_penalty = _status_value("player", "sedate")
	if energy_penalty > 0:
		_remove_status("player", "sedate")
	var energy_bonus = _consume_player_buff_amount("next_turn_energy_add")
	var carried_energy = int(battle.get("carried_energy", 0))
	battle["carried_energy"] = 0
	var max_energy = maxi(0, state.energy + _power_total("base_energy_add"))
	battle["max_energy"] = max_energy
	battle["energy"] = maxi(0, max_energy + energy_bonus + carried_energy - energy_penalty)
	var draw_bonus = _consume_player_buff_amount("next_turn_draw_add") + _relic_bonus_total("turn_start_draw_add")
	if is_first_turn:
		draw_bonus += _relic_bonus_total("battle_start_draw_add")
	_apply_relic_turn_start_effects()
	var pre_draw_hand_size = _ensure_array(battle.get("hand", [])).size()
	var draw_count = maxi(0, 5 + draw_bonus)
	_draw_cards(draw_count)
	_handle_power_turn_start(pre_draw_hand_size)
	_apply_relic_hand_cost_adjustments()
	_apply_card_locking_turn_start()
	_update_enemy_intent()

func _execute_enemy_turn() -> void:
	if state.phase != "battle":
		return
	var battle = _battle()
	for index_variant in _living_enemy_indices():
		if state.phase != "battle":
			return
		if not _set_current_enemy_index(int(index_variant)):
			continue
		battle["enemy_block"] = 0
		_write_enemy_mirror_to_current()
		_sync_enemy_phase()
		var action_id = _current_enemy_action_id()
		var action_data = _current_enemy_action_data(action_id)
		var enemy_name = _enemy_display_name(_current_enemy_state())
		if action_id == "":
			state.log_event("%s は様子を見ている。" % enemy_name)
		else:
			state.log_event("%s の行動: %s" % [enemy_name, _intent_text_for_action(action_id, action_data)])
			for effect_variant in _ensure_array(action_data.get("effects", [])):
				_apply_battle_effect(_ensure_dict(effect_variant), "enemy", "player")
				if state.phase != "battle":
					return
			_apply_enemy_action_specials(action_id)
			if state.phase != "battle":
				return
			_flush_battle_backflows()
			battle["enemy_pattern_index"] = int(battle.get("enemy_pattern_index", 0)) + 1
		_write_enemy_mirror_to_current()
		_tick_statuses("enemy")
		_tick_decaying_buffs("enemy")
		_write_enemy_mirror_to_current()
	if state.hp <= 0:
		_handle_defeat(_enemy_group_name())
		return
	_handle_enemy_turn_end_specials()
	if state.phase != "battle":
		return
	battle["turn"] = int(battle.get("turn", 1)) + 1
	_begin_player_turn()

func _apply_battle_effects(effects: Array, actor_side: String, default_target_side: String, card: Dictionary = {}) -> void:
	for effect_variant in effects:
		_apply_battle_effect(_ensure_dict(effect_variant), actor_side, default_target_side, card)
		if state.phase != "battle":
			return

func _apply_battle_effect(effect: Dictionary, actor_side: String, default_target_side: String, card: Dictionary = {}) -> void:
	var op = str(effect.get("op", ""))
	match op:
		"hp_damage":
			if _effect_targets_enemy_group(effect, actor_side, default_target_side):
				_apply_effect_to_enemy_group(effect, actor_side, default_target_side, card)
				return
			if _effect_targets_random_enemy(effect, actor_side, default_target_side):
				_apply_effect_to_random_enemies(effect, actor_side, default_target_side, card)
				return
			if _effect_targets_all_enemies(effect, actor_side, default_target_side):
				_apply_effect_to_all_enemies(effect, actor_side, default_target_side, card)
				return
			var target_side = _resolve_target_side(effect, actor_side, default_target_side)
			var damage_amount = int(effect.get("amount", 0))
			if actor_side == "player" and not card.is_empty() and str(card.get("type", "")) == "attack":
				damage_amount += _relic_bonus_total("attack_damage_add")
				damage_amount += _power_attack_damage_add(card, effect)
				damage_amount += _buff_amount(actor_side, "offense")
			_deal_damage(actor_side, target_side, damage_amount, int(effect.get("times", 1)))
		"hp_heal":
			if _effect_targets_enemy_group(effect, actor_side, default_target_side):
				_apply_effect_to_enemy_group(effect, actor_side, default_target_side, card)
				return
			if _effect_targets_random_enemy(effect, actor_side, default_target_side):
				_apply_effect_to_random_enemies(effect, actor_side, default_target_side, card)
				return
			if _effect_targets_all_enemies(effect, actor_side, default_target_side):
				_apply_effect_to_all_enemies(effect, actor_side, default_target_side, card)
				return
			var heal_target = _resolve_target_side(effect, actor_side, default_target_side)
			_heal_side(heal_target, int(effect.get("amount", 0)))
		"block_add":
			if _effect_targets_enemy_group(effect, actor_side, default_target_side):
				_apply_effect_to_enemy_group(effect, actor_side, default_target_side, card)
				return
			if _effect_targets_random_enemy(effect, actor_side, default_target_side):
				_apply_effect_to_random_enemies(effect, actor_side, default_target_side, card)
				return
			if _effect_targets_all_enemies(effect, actor_side, default_target_side):
				_apply_effect_to_all_enemies(effect, actor_side, default_target_side, card)
				return
			var block_target = _resolve_target_side(effect, actor_side, default_target_side)
			var block_amount = int(effect.get("amount", 0))
			if actor_side == "player" and not card.is_empty() and str(card.get("type", "")) == "skill":
				block_amount += _relic_bonus_total("block_card_block_add")
				block_amount += _power_skill_block_add()
			_change_block(block_target, block_amount)
		"draw":
			if actor_side == "player":
				_draw_cards(int(effect.get("amount", 0)))
		"energy_add":
			if actor_side == "player":
				_battle()["energy"] = int(_battle().get("energy", 0)) + int(effect.get("amount", 0))
		"status_add":
			if _effect_targets_enemy_group(effect, actor_side, default_target_side):
				_apply_effect_to_enemy_group(effect, actor_side, default_target_side, card)
				return
			if _effect_targets_random_enemy(effect, actor_side, default_target_side):
				_apply_effect_to_random_enemies(effect, actor_side, default_target_side, card)
				return
			if _effect_targets_all_enemies(effect, actor_side, default_target_side):
				_apply_effect_to_all_enemies(effect, actor_side, default_target_side, card)
				return
			var status_target = _resolve_target_side(effect, actor_side, default_target_side)
			_add_status(status_target, str(effect.get("status", "")), int(effect.get("stacks", 1)))
		"status_remove":
			if _effect_targets_enemy_group(effect, actor_side, default_target_side):
				_apply_effect_to_enemy_group(effect, actor_side, default_target_side, card)
				return
			if _effect_targets_random_enemy(effect, actor_side, default_target_side):
				_apply_effect_to_random_enemies(effect, actor_side, default_target_side, card)
				return
			if _effect_targets_all_enemies(effect, actor_side, default_target_side):
				_apply_effect_to_all_enemies(effect, actor_side, default_target_side, card)
				return
			var remove_target = _resolve_target_side(effect, actor_side, default_target_side)
			_remove_status(remove_target, str(effect.get("status", "")), int(effect.get("stacks", -1)))
		"card_add":
			_add_battle_card(str(effect.get("card_id", "")), str(effect.get("to", "discard")), bool(effect.get("permanent", false)), int(effect.get("count", 1)))
		"hand_discard_random":
			_discard_random_from_hand(int(effect.get("count", 1)))
		"buff_add":
			if _effect_targets_enemy_group(effect, actor_side, default_target_side):
				_apply_effect_to_enemy_group(effect, actor_side, default_target_side, card)
				return
			if _effect_targets_random_enemy(effect, actor_side, default_target_side):
				_apply_effect_to_random_enemies(effect, actor_side, default_target_side, card)
				return
			if _effect_targets_all_enemies(effect, actor_side, default_target_side):
				_apply_effect_to_all_enemies(effect, actor_side, default_target_side, card)
				return
			var buff_target = actor_side if actor_side == "player" and not effect.has("target") else _resolve_target_side(effect, actor_side, default_target_side)
			var meta = _ensure_dict(effect.get("meta", {}))
			_add_buff(buff_target, str(effect.get("buff_id", "")), int(effect.get("turns", 1)), meta)
		"mp_add":
			state.mp += int(effect.get("amount", 0))
		"pressure_add":
			_apply_backflow_pressure(int(effect.get("amount", 0)))
		"st_add":
			_change_st(int(effect.get("amount", 0)))
		"st_sub":
			_change_st(-int(effect.get("amount", 0)))
		"card_upgrade":
			_upgrade_random_cards(int(effect.get("count", 1)))

func _effect_targets_all_enemies(effect: Dictionary, actor_side: String, default_target_side: String) -> bool:
	return str(effect.get("target", "")) == "all_enemies" and _resolve_target_side(effect, actor_side, default_target_side) == "enemy"

func _effect_targets_random_enemy(effect: Dictionary, actor_side: String, default_target_side: String) -> bool:
	return str(effect.get("target", "")) == "random_enemy" and default_target_side == "enemy"

func _effect_targets_enemy_group(effect: Dictionary, actor_side: String, default_target_side: String) -> bool:
	if default_target_side != "enemy":
		return false
	return _enemy_group_target_ids().has(str(effect.get("target", "")))

func _enemy_group_target_ids() -> Array:
	return ["front_enemy", "same_row", "back_enemy", "lowest_hp_enemy", "highest_attack_enemy"]

func _apply_effect_to_all_enemies(effect: Dictionary, actor_side: String, default_target_side: String, card: Dictionary = {}) -> void:
	var single = effect.duplicate(true)
	single["target"] = "target"
	if actor_side == "player":
		state.log_event("対象ルール all_enemies: %s" % _enemy_names_for_indices(_living_enemy_indices()))
	for index_variant in _living_enemy_indices():
		if state.phase != "battle":
			return
		if _set_current_enemy_index(int(index_variant)):
			_apply_battle_effect(single, actor_side, default_target_side, card)
	_sync_enemy_mirror_from_current()

func _apply_effect_to_random_enemies(effect: Dictionary, actor_side: String, default_target_side: String, card: Dictionary = {}) -> void:
	var single = effect.duplicate(true)
	var times = maxi(1, int(single.get("times", 1)))
	single["target"] = "target"
	single["times"] = 1
	if actor_side == "player":
		state.log_event("対象ルール random_enemy: %d回" % times)
	for _i in range(times):
		var living = _living_enemy_indices()
		if living.is_empty() or state.phase != "battle":
			return
		var index = int(living[rng.randi_range(0, living.size() - 1)])
		if _set_current_enemy_index(index):
			_apply_battle_effect(single, actor_side, default_target_side, card)
	_sync_enemy_mirror_from_current()

func _deal_damage(attacker_side: String, target_side: String, amount: int, times: int) -> void:
	for _i in range(times):
		var damaged_enemy_index = _current_enemy_index() if target_side == "enemy" else -1
		var dmg = amount
		var consume_pursuit = false
		if _status_value(attacker_side, "weak") > 0:
			dmg = int(floor(dmg * 0.75))
		if attacker_side == "enemy":
			dmg += _enemy_attack_bonus()
			dmg = int(round(float(dmg) * _enemy_group_attack_multiplier()))
			dmg = int(round(float(dmg) * _enemy_damage_multiplier()))
			consume_pursuit = _status_value("enemy", "pursuit") > 0
		if _status_value(target_side, "vulnerable") > 0:
			dmg = int(round(dmg * 1.5))
		if target_side == "enemy":
			dmg = _apply_enemy_damage_reduction(dmg)
		elif target_side == "player":
			dmg = _apply_player_damage_modifiers(dmg)
		dmg = maxi(0, dmg)
		var player_block_before = int(_battle().get("player_block", 0)) if target_side == "player" else 0
		var dealt = _apply_damage_to_side(target_side, dmg)
		if attacker_side == "enemy" and target_side == "player" and dmg > 0:
			_queue_enemy_attack_effect(dmg, mini(player_block_before, dmg), dealt)
		if dealt > 0 and target_side == "enemy":
			var enemies = _ensure_array(_battle().get("enemies", []))
			var damaged_enemy = _ensure_dict(enemies[damaged_enemy_index]) if damaged_enemy_index >= 0 and damaged_enemy_index < enemies.size() else {}
			state.log_event("%s に%dダメージ。" % [_enemy_display_name(damaged_enemy), dealt])
		if consume_pursuit:
			_remove_status("enemy", "pursuit")
		if attacker_side == "player":
			_battle()["turn_player_damage"] = int(_battle().get("turn_player_damage", 0)) + dealt
		if target_side == "enemy" and int(_battle().get("enemy_hp", 0)) <= 0:
			_handle_enemy_defeated(damaged_enemy_index)
			if state.phase != "battle":
				return
		if target_side == "player" and state.hp <= 0:
			_handle_defeat(_enemy_group_name())
			return

func _queue_enemy_attack_effect(total_damage: int, blocked_damage: int, hp_damage: int) -> void:
	var attacker = _current_enemy_state()
	var event = {
		"source_enemy_index": _current_enemy_index(),
		"source_slot_index": int(attacker.get("slot_index", _current_enemy_index())),
		"total_damage": total_damage,
		"blocked_damage": blocked_damage,
		"hp_damage": hp_damage,
		"block_broken": blocked_damage > 0 and int(_battle().get("player_block", 0)) <= 0,
	}
	_battle()["enemy_attack_effect_serial"] = int(_battle().get("enemy_attack_effect_serial", 0)) + 1
	var pending = _ensure_array(_battle().get("pending_enemy_attack_effects", []))
	pending.append(event)
	while pending.size() > 16:
		pending.pop_front()
	_battle()["pending_enemy_attack_effects"] = pending

func _heal_side(side: String, amount: int) -> void:
	if side == "enemy":
		_battle()["enemy_hp"] = mini(int(_battle().get("enemy_max_hp", 0)), int(_battle().get("enemy_hp", 0)) + amount)
		_write_enemy_mirror_to_current()
	else:
		state.hp = mini(state.max_hp, state.hp + amount)

func _change_block(side: String, amount: int) -> void:
	if amount > 0:
		amount += _buff_amount(side, "defense")
	if side == "enemy":
		_battle()["enemy_block"] = maxi(0, int(_battle().get("enemy_block", 0)) + amount)
		_write_enemy_mirror_to_current()
	else:
		_battle()["player_block"] = maxi(0, int(_battle().get("player_block", 0)) + amount)
		if state.phase == "battle" and amount > 0:
			_try_unlock_locked_cards_from_block()

func _apply_damage_to_side(side: String, amount: int) -> int:
	if amount <= 0:
		return 0
	if side == "enemy":
		var damaged_enemy_index = _current_enemy_index()
		var block = int(_battle().get("enemy_block", 0))
		var blocked = mini(block, amount)
		if blocked > 0:
			_battle()["block_absorb_serial"] = int(_battle().get("block_absorb_serial", 0)) + 1
			_battle()["last_block_absorb_side"] = "enemy"
			_battle()["last_block_absorb_enemy_index"] = damaged_enemy_index
		_battle()["enemy_block"] = block - blocked
		var hp_damage = amount - blocked
		_battle()["enemy_hp"] = maxi(0, int(_battle().get("enemy_hp", 0)) - hp_damage)
		if hp_damage > 0:
			_battle()["hp_damage_serial"] = int(_battle().get("hp_damage_serial", 0)) + 1
			_battle()["last_hp_damage_side"] = "enemy"
			_battle()["last_hp_damage_enemy_index"] = damaged_enemy_index
		_write_enemy_mirror_to_current()
		return hp_damage
	var player_block = int(_battle().get("player_block", 0))
	var player_blocked = mini(player_block, amount)
	if player_blocked > 0:
		_battle()["block_absorb_serial"] = int(_battle().get("block_absorb_serial", 0)) + 1
		_battle()["last_block_absorb_side"] = "player"
		_battle()["last_block_absorb_enemy_index"] = -1
	_battle()["player_block"] = player_block - player_blocked
	var dealt = amount - player_blocked
	state.hp = maxi(0, state.hp - dealt)
	if dealt > 0:
		_battle()["hp_damage_serial"] = int(_battle().get("hp_damage_serial", 0)) + 1
		_battle()["last_hp_damage_side"] = "player"
		_battle()["last_hp_damage_enemy_index"] = -1
		_handle_power_player_damaged()
	return dealt

func _handle_enemy_defeated(defeated_index: int = -1) -> void:
	var index = defeated_index if defeated_index >= 0 else int(_battle().get("selected_enemy_index", -1))
	var enemies = _ensure_array(_battle().get("enemies", []))
	if index < 0 or index >= enemies.size():
		return
	var defeated = _ensure_dict(enemies[index])
	var defeated_data = _ensure_dict(defeated.get("data", {}))
	var defeated_tier = str(defeated_data.get("tier", _battle().get("kind", "common")))
	var effect_kind = "boss" if ["boss", "final"].has(defeated_tier) or ["boss", "final"].has(str(_battle().get("kind", ""))) else "elite" if defeated_tier == "elite" else "common"
	state.enemy_defeat_effect_serial += 1
	var defeat_effect = {
		"enemy": defeated_data.duplicate(true),
		"enemy_index": index,
		"slot_index": int(defeated.get("slot_index", index)),
		"effect_kind": effect_kind
	}
	state.last_enemy_defeat_effect = defeat_effect.duplicate(true)
	state.pending_enemy_defeat_effects.append(defeat_effect)
	while state.pending_enemy_defeat_effects.size() > 6:
		state.pending_enemy_defeat_effects.pop_front()
	defeated["hp"] = 0
	defeated["block"] = 0
	defeated["alive"] = false
	enemies[index] = defeated
	_battle()["enemies"] = enemies
	state.log_event("%s を倒した。" % _enemy_display_name(defeated))
	var relic_mp = _relic_bonus_total("enemy_defeat_mp_add")
	if relic_mp != 0:
		state.mp += relic_mp
		state.log_event("レリック効果で MP %s%d。" % ["+" if relic_mp >= 0 else "", relic_mp])
	_handle_power_enemy_defeated()
	var living = _living_enemy_indices()
	if living.is_empty():
		_on_battle_victory()
		return
	_advance_back_row_if_front_cleared()
	living = _living_enemy_indices()
	_battle()["selected_enemy_index"] = int(living[0])
	_sync_enemy_mirror_from_current()

func _advance_back_row_if_front_cleared() -> void:
	if not _living_enemy_indices_in_row("front").is_empty():
		return
	var back_indices = _living_enemy_indices_in_row("back")
	if back_indices.is_empty():
		return
	var destination_slots = [1] if back_indices.size() == 1 else [0, 2]
	var enemies = _ensure_array(_battle().get("enemies", []))
	var names = []
	for i in range(back_indices.size()):
		var enemy_index = int(back_indices[i])
		var enemy_state = _ensure_dict(enemies[enemy_index])
		_set_enemy_formation_position(enemy_state, int(destination_slots[i]), "front")
		enemies[enemy_index] = enemy_state
		names.append(str(_ensure_dict(enemy_state.get("data", {})).get("name", "敵")))
	_battle()["enemies"] = enemies
	state.log_event("前列が空いた。%s が前へ出た。" % "、".join(names))

func _add_status(side: String, status_id: String, amount: int) -> void:
	if status_id == "":
		return
	if side == "enemy" and status_id == "vulnerable":
		amount += _power_vulnerable_duration_add()
	var statuses = _status_map(side)
	statuses[status_id] = int(statuses.get(status_id, 0)) + amount
	_set_status_map(side, statuses)

func _remove_status(side: String, status_id: String, amount: int = -1) -> void:
	if status_id == "debuff":
		_remove_debuffs(side, amount)
		return
	var statuses = _status_map(side)
	if not statuses.has(status_id):
		return
	if amount < 0:
		statuses.erase(status_id)
	else:
		statuses[status_id] = int(statuses.get(status_id, 0)) - amount
		if int(statuses[status_id]) <= 0:
			statuses.erase(status_id)
	_set_status_map(side, statuses)

func _remove_debuffs(side: String, amount: int = -1) -> void:
	var statuses = _status_map(side)
	for status_id in ["weak", "vulnerable", "sedate"]:
		if not statuses.has(status_id):
			continue
		if amount < 0:
			statuses.erase(status_id)
		else:
			statuses[status_id] = int(statuses.get(status_id, 0)) - amount
			if int(statuses[status_id]) <= 0:
				statuses.erase(status_id)
	_set_status_map(side, statuses)

func _status_value(side: String, status_id: String) -> int:
	return int(_status_map(side).get(status_id, 0))

func _tick_statuses(side: String) -> void:
	var statuses = _status_map(side)
	for status_id in ["weak", "vulnerable"]:
		if statuses.has(status_id):
			statuses[status_id] = int(statuses[status_id]) - 1
			if int(statuses[status_id]) <= 0:
				statuses.erase(status_id)
	_set_status_map(side, statuses)

func _tick_decaying_buffs(side: String) -> void:
	var buffs = _buff_map(side)
	for buff_id in ["offense", "defense"]:
		if not buffs.has(buff_id):
			continue
		var entry = _ensure_dict(buffs[buff_id])
		entry["amount"] = int(entry.get("amount", 0)) - 1
		if int(entry["amount"]) <= 0:
			buffs.erase(buff_id)
		else:
			buffs[buff_id] = entry
	_set_buff_map(side, buffs)

func _add_buff(side: String, buff_id: String, turns: int, meta: Dictionary = {}) -> void:
	if buff_id == "":
		return
	var buffs = _buff_map(side)
	var current = _ensure_dict(buffs.get(buff_id, {}))
	current["turns"] = maxi(int(current.get("turns", 0)), turns)
	current["amount"] = int(current.get("amount", 0)) + int(meta.get("amount", 0))
	if meta.has("mul"):
		current["mul"] = float(current.get("mul", 1.0)) * float(meta.get("mul", 1.0))
	buffs[buff_id] = current
	_set_buff_map(side, buffs)

func _buff_amount(side: String, buff_id: String) -> int:
	return int(_ensure_dict(_buff_map(side).get(buff_id, {})).get("amount", 0))

func _consume_player_buff_amount(buff_id: String) -> int:
	var buffs = _buff_map("player")
	if not buffs.has(buff_id):
		return 0
	var entry = _ensure_dict(buffs[buff_id])
	var amount = int(entry.get("amount", 0))
	var turns = int(entry.get("turns", 1)) - 1
	if turns <= 0:
		buffs.erase(buff_id)
	else:
		entry["turns"] = turns
		buffs[buff_id] = entry
	_set_buff_map("player", buffs)
	return amount

func _current_player_hand_limit() -> int:
	var buffs = _buff_map("player")
	var hand_limit_add = 0
	if buffs.has("hand_limit_add"):
		hand_limit_add = int(_ensure_dict(buffs["hand_limit_add"]).get("amount", 0))
	return maxi(0, 10 + hand_limit_add)

func _draw_cards(count: int) -> void:
	for _i in range(count):
		var battle = _battle()
		if _ensure_array(battle.get("hand", [])).size() >= _current_player_hand_limit():
			return
		if _ensure_array(battle.get("draw_pile", [])).is_empty():
			_reshuffle_discard_into_draw()
		if _ensure_array(battle.get("draw_pile", [])).is_empty():
			return
		var draw_pile = _ensure_array(battle.get("draw_pile", []))
		var card = _ensure_dict(draw_pile.pop_back())
		battle["draw_pile"] = draw_pile
		var hand = _ensure_array(battle.get("hand", []))
		hand.append(card)
		battle["hand"] = hand
		_apply_on_draw_effects(card)
		if state.phase != "battle":
			return

func _reshuffle_discard_into_draw() -> void:
	var battle = _battle()
	var discard = _ensure_array(battle.get("discard_pile", []))
	if discard.is_empty():
		return
	_shuffle_with_rng(discard)
	battle["draw_pile"] = discard
	battle["discard_pile"] = []

func _apply_on_draw_effects(card: Dictionary) -> void:
	for effect in _ensure_array(card.get("on_draw_effects", [])):
		_apply_battle_effect(_ensure_dict(effect), "player", "enemy", card)
		if state.phase != "battle":
			return

func _apply_hand_end_turn_effects() -> void:
	var hand = _ensure_array(_battle().get("hand", []))
	for card_variant in hand:
		var card = _ensure_dict(card_variant)
		for effect in _ensure_array(card.get("end_turn_effects", [])):
			_apply_battle_effect(_ensure_dict(effect), "player", "enemy", card)
			if state.phase != "battle":
				return

func _discard_hand_all() -> void:
	var battle = _battle()
	var hand = _ensure_array(battle.get("hand", []))
	var discard = _ensure_array(battle.get("discard_pile", []))
	for card in hand:
		discard.append(_sanitize_battle_card(card))
	battle["hand"] = []
	battle["discard_pile"] = discard

func _discard_random_from_hand(count: int) -> void:
	var battle = _battle()
	var hand = _ensure_array(battle.get("hand", []))
	var discard = _ensure_array(battle.get("discard_pile", []))
	for _i in range(count):
		if hand.is_empty():
			break
		var pick = rng.randi_range(0, hand.size() - 1)
		discard.append(_sanitize_battle_card(hand[pick]))
		hand.remove_at(pick)
	battle["hand"] = hand
	battle["discard_pile"] = discard

func _add_battle_card(card_id: String, to: String, permanent: bool, count: int) -> void:
	for _i in range(count):
		var card = data.get_card(card_id)
		if card.is_empty():
			continue
		if permanent:
			state.deck.append(card.duplicate(true))
		match to:
			"hand":
				var hand = _ensure_array(_battle().get("hand", []))
				hand.append(card)
				_battle()["hand"] = hand
			"deck":
				var draw = _ensure_array(_battle().get("draw_pile", []))
				draw.append(card)
				_battle()["draw_pile"] = draw
			_:
				_append_battle_card("discard_pile", card)

func _append_battle_card(zone: String, card: Dictionary) -> void:
	var cards = _ensure_array(_battle().get(zone, []))
	cards.append(_sanitize_battle_card(card))
	_battle()[zone] = cards

func _handle_player_turn_start_specials() -> void:
	for special_variant in _active_enemy_specials():
		var special = _ensure_dict(special_variant)
		match str(special.get("id", "")):
			"final_blank_each_turn":
				_add_battle_card(str(special.get("card_id", "curse_blank")), "discard", false, 1)
				state.log_event("白紙の呪いが戦闘に紛れ込む。")
			"fiction_cleanse":
				var removed = 0
				for status_id in ["weak", "vulnerable"]:
					var before = _status_value("enemy", status_id)
					if before > 0:
						_remove_status("enemy", status_id)
						removed += before
				if removed > 0:
					state.log_event("理想の世界がひびを塗り潰した。")
				var block = int(special.get("block_each_turn", 0))
				if block > 0:
					_change_block("enemy", block)
					state.log_event("理想の世界が敵を守る。")

func _handle_player_end_turn_specials() -> void:
	for special_variant in _active_enemy_specials():
		var special = _ensure_dict(special_variant)
		if str(special.get("id", "")) == "pursuit_on_many_cards":
			if int(_battle().get("played_this_turn", 0)) >= int(special.get("threshold", 5)):
				_add_status("enemy", "pursuit", int(special.get("stack_per_trigger", 1)))
				state.log_event("敵の『追跡』が強まった。")

func _handle_enemy_turn_end_specials() -> void:
	_record_player_damage_history()
	_update_corridor_loop_after_turn()
	for special_variant in _active_enemy_specials():
		var special = _ensure_dict(special_variant)
		match str(special.get("id", "")):
			"task_deadline":
				_check_damage_window_special(special, "課題")
			"final_door_check":
				_check_damage_window_special(special, "扉")
	if state.phase == "battle":
		_trim_player_damage_history()

func _sync_enemy_phase(force_reset: bool = false) -> void:
	var battle = _battle()
	if battle.is_empty():
		return
	_sync_enemy_mirror_from_current()
	var enemy = _ensure_dict(battle.get("enemy", {}))
	var phases = _ensure_array(enemy.get("phases", []))
	if phases.is_empty():
		return
	var hp_pct = float(int(battle.get("enemy_hp", 0))) / maxi(1.0, float(int(battle.get("enemy_max_hp", 1))))
	var new_index = 0
	for i in range(phases.size()):
		var phase = _ensure_dict(phases[i])
		if hp_pct <= float(phase.get("enter_at_hp_pct", 1.0)):
			new_index = i
	var current_index = int(battle.get("enemy_phase_index", 0))
	if force_reset or new_index != current_index:
		battle["enemy_phase_index"] = new_index
		battle["enemy_pattern_index"] = 0
		battle["player_damage_history"] = []
		battle["special_cycle_turns"] = 0
		battle["turn_player_damage"] = 0
		battle["window_turns"] = 0
		battle["damage_in_window"] = 0
		battle["phase_name"] = str(_ensure_dict(phases[new_index]).get("id", "phase"))
		state.log_event("敵の位相が %s に移った。" % str(battle.get("phase_name", "phase")))
	_write_enemy_mirror_to_current()

func _current_enemy_action_id() -> String:
	var battle = _battle()
	_sync_enemy_mirror_from_current()
	var enemy = _ensure_dict(battle.get("enemy", {}))
	var pattern = _current_enemy_pattern()
	if pattern.is_empty():
		return ""
	return str(pattern[int(battle.get("enemy_pattern_index", 0)) % pattern.size()])

func _current_enemy_pattern() -> Array:
	var battle = _battle()
	_sync_enemy_mirror_from_current()
	var enemy = _ensure_dict(battle.get("enemy", {}))
	var phases = _ensure_array(enemy.get("phases", []))
	if not phases.is_empty():
		var phase_index = clampi(int(battle.get("enemy_phase_index", 0)), 0, phases.size() - 1)
		var phase = _ensure_dict(phases[phase_index])
		return _ensure_array(phase.get("pattern", []))
	return _ensure_array(enemy.get("pattern", []))

func _current_enemy_action_data(action_id: String) -> Dictionary:
	_sync_enemy_mirror_from_current()
	var enemy = _ensure_dict(_battle().get("enemy", {}))
	return _ensure_dict(_ensure_dict(enemy.get("actions", {})).get(action_id, {}))

func _active_enemy_specials() -> Array:
	_sync_enemy_mirror_from_current()
	var enemy = _ensure_dict(_battle().get("enemy", {}))
	var result = []
	for special in _ensure_array(enemy.get("specials", [])):
		result.append(_ensure_dict(special).duplicate(true))
	var phases = _ensure_array(enemy.get("phases", []))
	if not phases.is_empty():
		var phase_index = clampi(int(_battle().get("enemy_phase_index", 0)), 0, phases.size() - 1)
		for special in _ensure_array(_ensure_dict(phases[phase_index]).get("specials", [])):
			result.append(_ensure_dict(special).duplicate(true))
	return result

func _enemy_attack_bonus() -> int:
	var bonus = _status_value("enemy", "fury")
	var pursuit_stacks = _status_value("enemy", "pursuit")
	if pursuit_stacks > 0:
		for special_variant in _active_enemy_specials():
			var special = _ensure_dict(special_variant)
			if str(special.get("id", "")) == "pursuit_on_many_cards":
				bonus += pursuit_stacks * int(special.get("attack_bonus_per_stack", 2))
	return bonus

func _enemy_damage_multiplier() -> float:
	var multiplier = 1.0
	for card_variant in _ensure_array(_battle().get("discard_pile", [])):
		var card = _ensure_dict(card_variant)
		for mod_variant in _ensure_array(card.get("passive_battle_mods", [])):
			var mod = _ensure_dict(mod_variant)
			if str(mod.get("mod", "")) == "enemy_damage_mul" and str(mod.get("active_if", "")) == "in_discard":
				multiplier *= float(mod.get("mul", 1.0))
	return multiplier

func _update_enemy_intent() -> void:
	if state.phase != "battle":
		return
	var intent_lines = []
	var selected_before = int(_battle().get("selected_enemy_index", 0))
	for index_variant in _living_enemy_indices():
		if not _set_current_enemy_index(int(index_variant)):
			continue
		var action_id = _current_enemy_action_id()
		var action_data = _current_enemy_action_data(action_id)
		var text = _intent_text_for_action(action_id, action_data)
		var enemies = _ensure_array(_battle().get("enemies", []))
		var enemy_state = _ensure_dict(enemies[int(index_variant)])
		enemy_state["next_intent"] = text
		enemy_state["next_intent_type"] = str(action_data.get("intent", "special"))
		enemies[int(index_variant)] = enemy_state
		_battle()["enemies"] = enemies
		intent_lines.append("%s: %s" % [str(_ensure_dict(enemy_state.get("data", {})).get("name", "敵")), text])
	if not _living_enemy_indices().is_empty():
		if not _set_current_enemy_index(selected_before):
			_set_current_enemy_index(int(_living_enemy_indices()[0]))
	_battle()["next_intent"] = " / ".join(intent_lines) if not intent_lines.is_empty() else "待機"

func _intent_text_for_action(action_id: String, action_data: Dictionary) -> String:
	if action_id == "":
		return "待機"
	var intent = _intent_label_for_ui(str(action_data.get("intent", "special")))
	var parts = []
	for effect_variant in _ensure_array(action_data.get("effects", [])):
		var effect = _ensure_dict(effect_variant)
		match str(effect.get("op", "")):
			"hp_damage":
				parts.append("%dダメージ" % (int(effect.get("amount", 0)) * int(effect.get("times", 1))))
			"block_add":
				parts.append("防御 %d" % int(effect.get("amount", 0)))
			"hp_heal":
				parts.append("回復 %d" % int(effect.get("amount", 0)))
			"status_add":
				parts.append("%s %d" % [_status_label_for_ui(str(effect.get("status", "status"))), int(effect.get("stacks", 1))])
			"card_add":
				parts.append("カード追加 %s" % str(effect.get("card_id", "card")))
	for part in _special_intent_parts(action_id):
		parts.append(part)
	return "%s: %s" % [intent, ", ".join(parts)]

func _on_battle_victory() -> void:
	if state.phase != "battle":
		return
	var battle = _battle().duplicate(true)
	var kind = str(battle.get("kind", "common"))
	var enemy = _ensure_dict(battle.get("encounter_leader", battle.get("enemy", {})))
	var enemy_name = _enemy_group_name()
	_apply_after_combat_effects(battle)
	state.battle = {}
	state.phase = "night_map"
	state.log_event("%s に勝利した。" % enemy_name)
	_apply_enemy_distortion_risk(enemy)
	_apply_relic_battle_end_effects(true)
	match kind:
		"common":
			var common_mp_reward = 3
			var relic_mp_bonus = _relic_bonus_total("common_win_mp_add")
			state.mp += common_mp_reward + relic_mp_bonus
			if relic_mp_bonus > 0:
				state.log_event("レリック効果で MP +%d。" % relic_mp_bonus)
			_open_card_reward("night_map", true, _reward_choice_count(3), "commonPlus")
		"elite":
			state.mp += 8
			var relic_choice_count = 3 + state.elite_reward_boost
			state.elite_reward_boost = 0
			_open_relic_reward(RETURN_AFTER_ELITE_RELIC_CARD, true, relic_choice_count, "elite", ["common", "uncommon", "rare"])
		"boss":
			state.mp += 10
			state.pending_memory_boss = enemy.duplicate(true)
			var boss_return_phase = "__boss_memory__"
			if _boss_relic_source_for_day(state.day) != "":
				boss_return_phase = RETURN_AFTER_BOSS_RELIC
			_open_card_reward(boss_return_phase, false, _reward_choice_count(3), "weighted")
		"final":
			_finish_run(true)

func _pick_enemy_for_kind(kind: String) -> Dictionary:
	match kind:
		"common":
			if data.common_enemies.is_empty():
				return {"name": "記憶の断片", "max_hp": 40, "pattern": []}
			return _ensure_dict(data.common_enemies[rng.randi_range(0, data.common_enemies.size() - 1)]).duplicate(true)
		"elite":
			if data.elite_enemies.is_empty():
				return {"name": "濃い気配", "max_hp": 60, "pattern": []}
			return _ensure_dict(data.elite_enemies[rng.randi_range(0, data.elite_enemies.size() - 1)]).duplicate(true)
		"boss":
			var pool = data.boss_pool_for_day(state.day)
			if not pool.is_empty():
				return _ensure_dict(pool[rng.randi_range(0, pool.size() - 1)]).duplicate(true)
			return data.boss_for_day(state.day)
		_:
			return {"name": "影", "max_hp": 40, "pattern": []}

func _boss_relic_source_for_day(day: int) -> String:
	match day:
		2:
			return "boss_day2"
		4:
			return "boss_day4"
		6:
			return "boss_day6"
		_:
			return ""

func _defeat_mp_loss_for_day(day: int) -> int:
	var defeat = _ensure_dict(data.run_config.get("defeat", {}))
	var by_day = _ensure_dict(defeat.get("mp_loss_by_day", {}))
	return int(by_day.get(str(clampi(day, 1, 7)), defeat.get("base_mp_loss", 8)))

func _configure_normal_final_boss(enemy: Dictionary) -> Dictionary:
	if enemy.is_empty():
		return enemy
	var has_mirror_self = false
	for special_variant in _ensure_array(enemy.get("specials", [])):
		if str(_ensure_dict(special_variant).get("id", "")) == "mirror_self":
			has_mirror_self = true
			break
	if not has_mirror_self:
		return enemy
	var attack_cards = 0
	var skill_cards = 0
	var memory_cards = 0
	for card_variant in state.deck:
		var card = _ensure_dict(card_variant)
		match str(card.get("type", "")):
			"attack":
				attack_cards += 1
			"skill":
				skill_cards += 1
		if str(card.get("rarity", "")) == "memory":
			memory_cards += 1
	var tuned = enemy.duplicate(true)
	tuned["max_hp"] = 150 + (state.deck.size() * 2) + (memory_cards * 4)
	var actions = _ensure_dict(tuned.get("actions", {})).duplicate(true)
	if actions.has("m_slash"):
		var slash = _ensure_dict(actions["m_slash"]).duplicate(true)
		var effects = _ensure_array(slash.get("effects", [])).duplicate(true)
		if not effects.is_empty():
			effects[0] = _ensure_dict(effects[0]).duplicate(true)
			effects[0]["amount"] = 7 + attack_cards
			slash["effects"] = effects
		actions["m_slash"] = slash
	if actions.has("m_guard"):
		var guard = _ensure_dict(actions["m_guard"]).duplicate(true)
		var effects_guard = _ensure_array(guard.get("effects", [])).duplicate(true)
		if not effects_guard.is_empty():
			effects_guard[0] = _ensure_dict(effects_guard[0]).duplicate(true)
			effects_guard[0]["amount"] = 10 + skill_cards
			guard["effects"] = effects_guard
		actions["m_guard"] = guard
	if actions.has("m_burst"):
		var burst = _ensure_dict(actions["m_burst"]).duplicate(true)
		var effects_burst = _ensure_array(burst.get("effects", [])).duplicate(true)
		if not effects_burst.is_empty():
			effects_burst[0] = _ensure_dict(effects_burst[0]).duplicate(true)
			effects_burst[0]["amount"] = 6 + memory_cards
			burst["effects"] = effects_burst
		actions["m_burst"] = burst
	tuned["actions"] = actions
	return tuned

func _configure_true_final_boss(enemy: Dictionary) -> Dictionary:
	var curse_count = 0
	for card_variant in state.deck:
		var card = _ensure_dict(card_variant)
		if str(card.get("type", "")) == "curse" or str(card.get("rarity", "")) == "curse":
			curse_count += 1
	var excess_cards = maxi(0, state.deck.size() - 24)
	var tuned = enemy.duplicate(true)
	tuned["max_hp"] = maxi(100, int(enemy.get("max_hp", 180)) - (curse_count * 12) - (excess_cards * 3))
	return tuned

func _open_card_reward(return_phase: String, advance_node: bool, count: int, mode: String) -> void:
	state.phase = "card_reward"
	state.pending_card_choices = data.random_reward_cards(rng, count, mode, {"day":state.day,"owned_unique_power_ids":_owned_unique_power_ids()})
	state.pending_relic_choices = []
	state.pending_delete_choices = []
	state.pending_return_phase = return_phase
	state.pending_advance_node = advance_node

func _owned_unique_power_ids() -> Array:
	var result = []
	for card_variant in state.deck:
		var card = _ensure_dict(card_variant)
		if str(card.get("type", "")) == "power" and bool(_ensure_dict(card.get("power", {})).get("unique", false)):
			result.append(str(card.get("base_id", card.get("id", ""))))
	return result

func _open_relic_reward(return_phase: String, advance_node: bool, count: int, source: String, rarity_ids: Array) -> void:
	state.phase = "relic_reward"
	state.pending_card_choices = []
	state.pending_delete_choices = []
	state.pending_relic_choices = data.random_relic_choices(rng, count, rarity_ids, source, state.relics)
	state.pending_return_phase = return_phase
	state.pending_advance_node = advance_node
	if state.pending_relic_choices.is_empty():
		if return_phase == RETURN_AFTER_ELITE_RELIC_CARD:
			_open_card_reward("night_map", advance_node, _reward_choice_count(3), "commonPlus")
			return
		if return_phase == "__boss_memory__":
			state.pending_return_phase = ""
			state.pending_advance_node = false
			state.phase = "memory_choice"
			return
		state.log_event("獲得できるレリックが見つからなかった。")
		_close_generic_subphase()

func _open_card_delete(return_phase: String, advance_node: bool) -> void:
	state.phase = "card_delete"
	state.pending_card_choices = []
	state.pending_relic_choices = []
	state.pending_return_phase = return_phase
	state.pending_advance_node = advance_node
	if return_phase != "shop":
		state.pending_shop_remove_cost = -1
	state.pending_delete_choices = []
	for entry_variant in data.removable_cards(state.deck):
		var entry = _ensure_dict(entry_variant)
		state.pending_delete_choices.append(int(entry.get("index", 0)))
	if state.pending_delete_choices.is_empty():
		state.log_event("削除できるカードがない。")
		_close_generic_subphase()

func _open_card_upgrade(return_phase: String, advance_node: bool, count: int = 1) -> void:
	state.phase = "card_upgrade"
	state.pending_card_choices = []
	state.pending_relic_choices = []
	state.pending_delete_choices = []
	state.pending_return_phase = return_phase
	state.pending_advance_node = advance_node
	state.pending_upgrade_count = maxi(0, count)
	_refresh_card_upgrade_choices()
	if state.pending_upgrade_count <= 0 or state.pending_upgrade_choices.is_empty():
		state.log_event("強化できるカードがない。")
		_close_card_upgrade_subphase()

func _refresh_card_upgrade_choices() -> void:
	state.pending_upgrade_choices = []
	for i in range(state.deck.size()):
		var card = _ensure_dict(state.deck[i])
		if card.get("upgrade") != null and not bool(card.get("upgraded", false)):
			state.pending_upgrade_choices.append(i)

func _close_card_upgrade_subphase() -> void:
	var nested_event_return = state.pending_return_phase == "event"
	var event_return_phase = str(state.current_event.get("_pending_return_phase", "")) if nested_event_return else ""
	var event_advance_node = bool(state.current_event.get("_pending_advance_node", false)) if nested_event_return else false
	var deferred_ambushes = _ensure_array(state.current_event.get("_pending_ambush_effects", [])).duplicate(true) if nested_event_return else []
	var deferred_goto_target = str(state.current_event.get("_pending_goto_target", "")) if nested_event_return else ""
	_close_generic_subphase()
	if nested_event_return and state.phase == "event":
		state.current_event.erase("_pending_return_phase")
		state.current_event.erase("_pending_advance_node")
		state.current_event.erase("_pending_ambush_effects")
		state.current_event.erase("_pending_goto_target")
		state.pending_return_phase = event_return_phase
		state.pending_advance_node = event_advance_node
		if not deferred_ambushes.is_empty():
			_complete_event_after_card_upgrade(deferred_ambushes, deferred_goto_target)

func _complete_event_after_card_upgrade(ambush_effects: Array, goto_target: String) -> void:
	if _resolve_event_ambushes(ambush_effects):
		return
	var event = state.current_event
	if goto_target == "" and _open_question_positive_bonus(event):
		return
	state.current_event = {}
	if goto_target == "__open_shop__":
		_enter_shop(true)
		return
	if state.pending_advance_node:
		var return_phase = state.pending_return_phase
		_clear_pending_phase()
		state.phase = return_phase
		_advance_after_node()
		return
	var next_phase = state.pending_return_phase if state.pending_return_phase != "" else "day"
	_clear_pending_phase()
	if next_phase == "__night_intro__":
		_open_night_map()
		return
	state.phase = next_phase
	if next_phase == "day":
		_after_day_resolution()

func _close_card_subphase() -> void:
	if state.pending_return_phase == RETURN_AFTER_BOSS_RELIC:
		var boss_source = _boss_relic_source_for_day(state.day)
		if boss_source != "":
			_open_relic_reward("__boss_memory__", false, 3, boss_source, ["boss"])
			return
		state.pending_return_phase = "__boss_memory__"
	if state.pending_return_phase == "__boss_memory__":
		state.pending_card_choices = []
		state.pending_relic_choices = []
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
	state.pending_relic_choices = []
	state.pending_delete_choices = []
	state.pending_upgrade_choices = []
	state.pending_upgrade_count = 0
	state.pending_shop_remove_cost = -1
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
	if state.current_node_index < 0 or state.current_node_index >= state.night_nodes.size():
		_finish_night()
		return
	var current = _ensure_dict(state.night_nodes[state.current_node_index]).duplicate(true)
	current["cleared"] = true
	current["available"] = false
	state.night_nodes[state.current_node_index] = current
	var next_indices = []
	for next_variant in _ensure_array(current.get("next", [])):
		var next_index = int(next_variant)
		if next_index >= 0 and next_index < state.night_nodes.size():
			next_indices.append(next_index)
	if next_indices.is_empty() and not current.has("next") and state.current_node_index + 1 < state.night_nodes.size():
		next_indices.append(state.current_node_index + 1)
	_set_night_frontier(next_indices)
	if state.night_frontier.is_empty():
		_finish_night()

func _finish_night() -> void:
	if state.day >= RunStateClass.MAX_DAY:
		_finish_run(true)
		return
	if state.day == RunStateClass.MAX_DAY - 1:
		if not _resolve_day6_ending_or_unlock_day7():
			return
	state.day += 1
	state.log_event("朝になった。Day %d へ進む。" % state.day)
	state.night_frontier = []
	_start_new_day()

func _resolve_day6_ending_or_unlock_day7() -> bool:
	if _is_tutorial_loop():
		_finish_instant_ending(str(data.ending_rules.get("loop1_fixed", "ed_hospital")), "六日目の夜がほどけ、白い天井が現実へつながった。")
		return false
	var plan = _resolve_final_route_plan()
	var route_id = str(plan.get("route_id", ""))
	if ["true", "fiction"].has(route_id):
		state.final_route_id = route_id
		state.final_route_locked = route_id
		state.log_event("%sへの道が開いた。Day7へ進む。" % str(plan.get("label", route_id)))
		return true
	if route_id == "secret":
		state.final_route_id = route_id
		state.final_route_locked = route_id
		_finish_instant_ending(str(plan.get("ending_id", "ed_secret_margin")), "三枚の栞が逆向きにページをめくり、夜の余白が開いた。")
		return false
	if route_id == "normal":
		state.final_route_id = route_id
		state.final_route_locked = route_id
		_finish_instant_ending(str(plan.get("ending_id", "ed_normal_clear")), "六日目の夜を越え、朝を選んだ。")
		return false
	_finish_instant_ending(str(plan.get("ending_id", "ed_bad2")), "六日目の夜の先で、記憶をつなぎ止められなかった。")
	return false

func _handle_defeat(source: String) -> void:
	var battle_snapshot = {}
	if state.phase == "battle":
		battle_snapshot = _battle().duplicate(true)
		_apply_after_combat_effects(battle_snapshot)
		_apply_relic_battle_end_effects(false)
	if str(battle_snapshot.get("kind", "")) == "final":
		state.battle = {}
		_finish_run(false)
		return
	state.battle = {}
	state.hp = state.max_hp
	var mp_loss = _defeat_mp_loss_for_day(state.day)
	state.mp -= mp_loss
	state.retire_count += 1
	state.night_frontier = []
	_clear_pending_enemy_warps()
	_clear_pending_forced_events()
	state.pending_memory_boss = {}
	state.log_event("%s に敗北。夢から覚めて MP -%d。Retire +1。" % [source, mp_loss])
	if _is_tutorial_loop():
		if state.day >= RunStateClass.MAX_DAY:
			_finish_instant_ending(str(data.ending_rules.get("loop1_fixed", "ed_hospital")), "白い天井が近づいた。")
			return
		state.mp = maxi(0, state.mp)
		state.day += 1
		_start_new_day()
		return
	if state.retire_count >= 3 and state.distortion < int(_ensure_dict(data.ending_rules.get("distortion", {})).get("fiction_min", 10)):
		_finish_instant_ending("ed_bad1", "沈む前に、夜がそこで途切れた。")
		return
	if state.mp < 0:
		_finish_instant_ending("ed_midrun_break", "記憶が尽き、夜をこれ以上つなぎ止められなかった。")
		return
	state.mp = maxi(0, state.mp)
	if state.day >= RunStateClass.MAX_DAY:
		_finish_instant_ending("ed_bad2", "Day7の底へ届く前に、夜が閉じた。")
		return
	state.day += 1
	_start_new_day()

func _finish_run(cleared: bool) -> void:
	state.phase = "ended"
	state.battle = {}
	var ending_id = _resolve_final_ending_id(cleared)
	_apply_ending(ending_id, "クリア" if cleared else "敗北")

func _finish_instant_ending(ending_id: String, message: String) -> void:
	state.phase = "ended"
	state.battle = {}
	if message != "":
		state.log_event(message)
	_apply_ending(ending_id, "終幕")

func _apply_ending(ending_id: String, result_label: String) -> void:
	var ending_info = _ensure_dict(data.ending_texts.get(ending_id, {}))
	state.ending_id = ending_id
	state.ending_title = str(ending_info.get("title", "Ending"))
	state.ending_text = data.load_res_text(str(ending_info.get("text_file", ""))).replace("{PLAYER}", "彼女")
	if state.ending_text == "":
		state.ending_text = "エンディング本文が見つからなかった。"
	state.log_event("%s / %s" % [result_label, state.ending_title])
	_record_ending_profile(ending_id)
	save_run()

func _record_ending_profile(ending_id: String) -> void:
	if ending_id == "":
		return
	if ending_id == str(data.ending_rules.get("loop1_fixed", "ed_hospital")):
		tutorial_cleared = true
	if not seen_endings.has(ending_id):
		seen_endings.append(ending_id)
	_record_run_history(ending_id)
	statistics = _ensure_statistics(statistics)
	statistics["total_runs"] = int(statistics.get("total_runs", 0)) + 1
	match ending_id:
		"ed_hospital":
			statistics["hospital_clear_count"] = int(statistics.get("hospital_clear_count", 0)) + 1
		"ed_true_clear":
			statistics["true_clear_count"] = int(statistics.get("true_clear_count", 0)) + 1
		"ed_normal_clear":
			statistics["normal_clear_count"] = int(statistics.get("normal_clear_count", 0)) + 1
		"ed_fiction_clear":
			statistics["fiction_clear_count"] = int(statistics.get("fiction_clear_count", 0)) + 1
		"ed_secret_margin":
			statistics["secret_clear_count"] = int(statistics.get("secret_clear_count", 0)) + 1
		_:
			if ending_id.begins_with("ed_bad") or ending_id.ends_with("_fail") or ending_id == "ed_midrun_break":
				statistics["bad_count"] = int(statistics.get("bad_count", 0)) + 1

func _record_run_history(ending_id: String) -> void:
	if state == null:
		return
	var story_seconds = 0.0
	for phase_id in ["event", "memory_choice", "final_choice", "card_reward", "relic_reward"]:
		story_seconds += float(state.phase_play_seconds.get(phase_id, 0.0))
	var group = "tutorial" if state.loop_index <= 1 else "loop2" if state.loop_index == 2 else "loop3_plus"
	run_history.append({
		"loop_index": state.loop_index,
		"group": group,
		"ending_id": ending_id,
		"ending_title": state.ending_title,
		"active_play_seconds": state.active_play_seconds,
		"battle_seconds": float(state.phase_play_seconds.get("battle", 0.0)),
		"story_seconds": story_seconds,
		"battle_count": state.run_battle_count,
		"battle_kinds": state.run_battle_kinds.duplicate(true),
		"completed_at_unix": int(Time.get_unix_time_from_system())
	})
	while run_history.size() > 100:
		run_history.remove_at(0)

func run_history_average(group: String) -> Dictionary:
	var count = 0
	var active_total = 0.0
	var battle_total = 0.0
	var story_total = 0.0
	var battle_count_total = 0.0
	for item_variant in run_history:
		var item = _ensure_dict(item_variant)
		if str(item.get("group", "")) != group:
			continue
		count += 1
		active_total += float(item.get("active_play_seconds", 0.0))
		battle_total += float(item.get("battle_seconds", 0.0))
		story_total += float(item.get("story_seconds", 0.0))
		battle_count_total += float(item.get("battle_count", 0.0))
	if count <= 0:
		return {"count": 0}
	return {
		"count": count,
		"active_play_seconds": active_total / count,
		"battle_seconds": battle_total / count,
		"story_seconds": story_total / count,
		"battle_count": battle_count_total / count
	}

func _default_statistics() -> Dictionary:
	return {
		"total_runs": 0,
		"hospital_clear_count": 0,
		"true_clear_count": 0,
		"normal_clear_count": 0,
		"fiction_clear_count": 0,
		"secret_clear_count": 0,
		"bad_count": 0
	}

func _ensure_statistics(value: Dictionary) -> Dictionary:
	var result = _default_statistics()
	for key in value.keys():
		result[str(key)] = int(value.get(key, 0))
	return result

func _resolve_final_ending_id(cleared: bool) -> String:
	if _is_tutorial_loop():
		return str(data.ending_rules.get("loop1_fixed", "ed_hospital"))
	var routes = _ensure_dict(data.ending_rules.get("routes", {}))
	var route_key = state.final_route_locked if state.final_route_locked != "" else state.final_route_id
	var route = _ensure_dict(routes.get(route_key, {}))
	if route.is_empty():
		return str(data.ending_rules.get("fallback_ending", "ed_normal_clear"))
	return str(route.get("win_ending" if cleared else "loss_ending", data.ending_rules.get("fallback_ending", "ed_normal_clear")))

func _resolve_final_route_plan() -> Dictionary:
	if _is_tutorial_loop():
		return {
			"ending_id": str(data.ending_rules.get("loop1_fixed", "ed_hospital")),
			"label": "白い天井"
		}
	var rules = data.ending_rules
	var distortion_rules = _ensure_dict(rules.get("distortion", {}))
	var backflow_rules = _ensure_dict(rules.get("backflow", {}))
	var routes = _ensure_dict(rules.get("routes", {}))
	var instant_endings = _ensure_dict(rules.get("instant_endings", {}))
	var distortion = state.distortion
	var backflow_count = state.backflow_total_count
	var reality_max = int(distortion_rules.get("reality_max", 5))
	var gray_max = int(distortion_rules.get("gray_max", 9))
	var fiction_min = int(distortion_rules.get("fiction_min", 10))
	if state.retire_count >= 3 and distortion < fiction_min:
		var bad1 = _ensure_dict(instant_endings.get("bad1", {}))
		return {
			"ending_id": str(bad1.get("ending", "ed_bad1")),
			"label": str(bad1.get("label", "沈む前に"))
		}
	var secret = _ensure_dict(rules.get("secret_ending", {}))
	var secret_books = _ensure_array(secret.get("required_books", []))
	var has_secret_books = not secret_books.is_empty()
	for book_id_variant in secret_books:
		if not state.completed_books.has(str(book_id_variant)):
			has_secret_books = false
			break
	if has_secret_books and distortion >= int(secret.get("distortion_min", 12)) and backflow_count >= int(secret.get("backflow_min", 25)):
		return {
			"route_id": "secret",
			"ending_id": str(secret.get("ending", "ed_secret_margin")),
			"label": str(secret.get("label", "余白の外"))
		}
	if backflow_count >= int(backflow_rules.get("bad_min", 25)):
		var overflow_bad = _ensure_dict(instant_endings.get("bad2", {}))
		return {
			"ending_id": str(overflow_bad.get("ending", "ed_bad2")),
			"label": str(overflow_bad.get("label", "届かなかった結末"))
		}
	if distortion <= reality_max:
		var true_route = _ensure_dict(routes.get("true", {}))
		if state.retire_count <= int(true_route.get("retire_max", 0)) and backflow_count <= int(true_route.get("backflow_max", 7)) and state.touch_count >= int(true_route.get("touch_min", 2)) and bool(state.flags.get("run_book_key_complete", false)):
			return {
				"route_id": "true",
				"label": str(true_route.get("label", "記憶の本体")),
				"boss_id": str(true_route.get("boss_id", ""))
			}
	var fiction = _ensure_dict(routes.get("fiction", {}))
	if state.retire_count >= 0 and state.retire_count <= int(fiction.get("retire_max", 3)) and distortion >= fiction_min:
		if backflow_count <= int(fiction.get("backflow_max", 24)):
			return {
				"route_id": "fiction",
				"label": str(fiction.get("label", "理想の世界")),
				"boss_id": str(fiction.get("boss_id", ""))
			}
	var normal = _ensure_dict(routes.get("normal", {}))
	if state.retire_count >= 0 and state.retire_count <= int(normal.get("retire_max", 2)) and distortion <= gray_max:
		if backflow_count <= int(normal.get("backflow_max", 14)):
			return {
				"route_id": "normal",
				"label": str(normal.get("label", "曖昧な自分")),
				"ending_id": str(normal.get("ending", "ed_normal_clear"))
			}
	var bad2 = _ensure_dict(instant_endings.get("bad2", {}))
	return {
		"ending_id": str(bad2.get("ending", "ed_bad2")),
		"label": str(bad2.get("label", "届かなかった結末"))
	}

func _enter_finale() -> void:
	if _is_tutorial_loop():
		state.final_route_id = ""
		_finish_instant_ending(str(data.ending_rules.get("loop1_fixed", "ed_hospital")), "最後の扉の前で、白い光景が現実へつながった。")
		return
	var plan = _resolve_final_route_plan()
	if state.final_route_locked in ["true", "fiction"]:
		var locked_rule = _ensure_dict(_ensure_dict(data.ending_rules.get("routes", {})).get(state.final_route_locked, {}))
		plan = {
			"route_id": state.final_route_locked,
			"label": str(locked_rule.get("label", state.final_route_locked)),
			"boss_id": str(locked_rule.get("boss_id", ""))
		}
	var route_id = str(plan.get("route_id", ""))
	state.final_route_id = route_id
	state.final_route_locked = route_id
	if route_id == "":
		_finish_instant_ending(str(plan.get("ending_id", data.ending_rules.get("fallback_ending", "ed_normal_clear"))), "Day7の底で、形になる前に夜が崩れた。")
		return
	state.log_event(_final_prelude_text(route_id))
	state.log_event("Day7の底で、最後の相手が形を取る。")
	var enemy = data.final_boss(route_id)
	if route_id == "normal":
		enemy = _configure_normal_final_boss(enemy)
	elif route_id == "true":
		enemy = _configure_true_final_boss(enemy)
	var template_id = "final_%s_formation" % route_id
	var enemies = _build_battle_enemies_from_template("final", template_id, {str(enemy.get("id", "")): enemy})
	if enemies.is_empty():
		_start_battle("final", enemy)
		return
	_start_battle_with_enemies("final", enemies, template_id)

func _rule_matches(rule: Dictionary) -> bool:
	if rule.has("when_all"):
		return _conditions_all_true(_ensure_array(rule.get("when_all", [])))
	if rule.has("when_any"):
		return _conditions_any_true(_ensure_array(rule.get("when_any", [])))
	return bool(rule.get("default", false))

func _is_true_ready() -> bool:
	return _resolve_final_route_plan().get("route_id", "") == "true"

func _final_prelude_text(route_id: String) -> String:
	match route_id:
		"true":
			return "\n".join([
				"白い扉の前に立っている。",
				"向こう側から、名前を呼ぶ声がする。",
				"",
				"逃げなかった記憶だけが、手の中で鍵の形をしている。",
				"開ければ、もう戻れない。",
				"それでも、ここまで来たのは、そのためだった。"
			])
		"normal":
			return "\n".join([
				"朝の光が、薄く差している。",
				"扉はまだ閉じている。",
				"名前も、教室も、白い部屋も、すべてが曖昧なままだ。",
				"",
				"けれど、足は動く。",
				"全部を思い出せなくても、今日を越えることはできる。"
			])
		"fiction":
			return "\n".join([
				"街は完成している。",
				"窓の灯りは温かく、道は迷わず、誰も責めない。",
				"",
				"遠くで白い部屋の気配がした。",
				"けれど、その輪郭はすぐにほどけて、街の光へ溶けていく。",
				"",
				"ここが本当なら、もう苦しまなくていい。"
			])
	return "最後の扉の前に立っている。"

func _event_is_available(event: Dictionary) -> bool:
	if event.is_empty():
		return false
	var event_id = str(event.get("id", ""))
	if bool(event.get("once_per_run", false)) and state.seen_events.has(event_id):
		return false
	return _conditions_all_true(_ensure_array(event.get("conditions", [])))

func _conditions_all_true(items: Array) -> bool:
	for item_variant in items:
		if not _condition_true(_ensure_dict(item_variant)):
			return false
	return true

func _conditions_any_true(items: Array) -> bool:
	for item_variant in items:
		if _condition_true(_ensure_dict(item_variant)):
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
		"relic_has":
			return _has_relic(str(condition.get("relic_id", "")))
		"relic_not":
			return not _has_relic(str(condition.get("relic_id", "")))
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
		"distortion":
			return state.distortion
		"st":
			return state.st
		"retire_count":
			return state.retire_count
		"escape_score":
			return state.escape_score
		"touch_count":
			return state.touch_count
		"loop_index":
			return _content_loop_index()
		"hp":
			return state.hp
		"max_hp":
			return state.max_hp
	return 0

func _apply_effects(effects: Array) -> void:
	for effect_variant in effects:
		var effect = _ensure_dict(effect_variant)
		match str(effect.get("op", "")):
			"hp_damage":
				state.hp = maxi(0, state.hp - int(effect.get("amount", 0)))
				state.log_event("HP -%d。" % int(effect.get("amount", 0)))
			"hp_heal":
				state.hp = mini(state.max_hp, state.hp + int(effect.get("amount", 0)))
				state.log_event("HP +%d。" % int(effect.get("amount", 0)))
			"mp_add":
				var mp_amount = int(effect.get("amount", 0))
				if _is_day_context():
					mp_amount += _relic_bonus_total("day_mp_gain_flat")
					mp_amount = int(round(float(mp_amount) * (1.0 + _relic_bonus_float_total("day_mp_gain_mul"))))
				state.mp += mp_amount
				state.log_event("MP %s%d。" % ["+" if mp_amount >= 0 else "", mp_amount])
			"distortion_add":
				_change_distortion(int(effect.get("amount", 0)), str(effect.get("reason", "")))
			"distortion_sub":
				_change_distortion(-int(effect.get("amount", 0)), str(effect.get("reason", "")))
			"pressure_add":
				_apply_backflow_pressure(int(effect.get("amount", 0)))
			"st_add":
				_change_st(int(effect.get("amount", 0)))
			"st_sub":
				_change_st(-int(effect.get("amount", 0)))
			"flag_add":
				_add_flag(str(effect.get("flag_id", "")))
			"buff_add":
				_apply_buff(effect)
			"queue_backflow_roll":
				_request_backflow_roll()
			"card_add":
				_add_card_to_deck(str(effect.get("card_id", "")), int(effect.get("count", 1)))
			"card_upgrade":
				_upgrade_random_cards(int(effect.get("count", 1)))
			"max_hp_add":
				var max_hp_amount = int(effect.get("amount", 0))
				state.max_hp += max_hp_amount
				state.hp = mini(state.max_hp, state.hp + max_hp_amount)
				state.log_event("最大 HP +%d。" % max_hp_amount)
			"base_energy_add":
				var energy_amount = int(effect.get("amount", 0))
				state.energy += energy_amount
				state.log_event("Base Energy +%d。" % energy_amount)
			"relic_add":
				_grant_relic(str(effect.get("relic_id", "")))
			"relic_random":
				var rarity_ids = _ensure_array(effect.get("rarities", ["common", "uncommon"]))
				var relic_choices = data.random_relic_choices(rng, int(effect.get("count", 1)), rarity_ids, str(effect.get("source", "")), state.relics)
				for relic_variant in relic_choices:
					_grant_relic(str(_ensure_dict(relic_variant).get("id", "")))

func _apply_buff(effect: Dictionary) -> void:
	var buff_id = str(effect.get("buff_id", ""))
	var meta = _ensure_dict(effect.get("meta", {}))
	var amount = int(meta.get("amount", 1))
	match buff_id:
		"next_night_block_start":
			state.first_battle_block_bonus += amount
			state.log_event("次の戦闘開始時の Block +%d。" % amount)
		"next_night_heal_start":
			state.night_start_heal_bonus += amount
			state.log_event("次の夜開始時に HP +%d。" % amount)
		"night_reward_extra_choice":
			state.reward_choice_bonus += amount
			state.log_event("次のカード報酬候補が +%d。" % amount)
		"night_elite_reward_boost":
			state.elite_reward_boost += amount
			state.log_event("次のエリート報酬が強化される。")
		"next_battles_enemy_warp":
			for _i in range(int(effect.get("turns", 1))):
				_queue_pending_enemy_warp(meta)
			state.log_event("この先の戦闘が歪む気配が増えた。")
		_:
			state.log_event("バフ %s を受けた。" % buff_id)

func _apply_night_prep_buffs() -> void:
	var heal_amount = state.night_start_heal_bonus + _relic_bonus_total("night_start_heal_add")
	if heal_amount > 0:
		state.hp = mini(state.max_hp, state.hp + heal_amount)
		state.log_event("夜の開始時回復で HP +%d。" % heal_amount)
	state.night_start_heal_bonus = 0

func _buy_shop_pack(mode: String, cost: int) -> void:
	if not _spend_mp(cost, "%s 購入" % mode):
		return
	_open_card_reward("shop", false, 3, mode)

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

func _reward_choice_count(base: int) -> int:
	var count = base + _consume_reward_choice_bonus() + _relic_bonus_total("card_reward_choice_add")
	return count

func _apply_relic_battle_start_effects() -> void:
	for relic_id_variant in state.relics:
		var relic = data.get_relic(str(relic_id_variant))
		for status_variant in _ensure_array(_ensure_dict(relic.get("passive", {})).get("battle_start_enemy_statuses", [])):
			var status = _ensure_dict(status_variant)
			_add_status("enemy", str(status.get("status", "")), int(status.get("stacks", 1)))
			state.log_event("レリック効果で敵に %s +%d。" % [str(status.get("status", "status")), int(status.get("stacks", 1))])

func _apply_relic_turn_start_effects() -> void:
	var roll_block = 0
	for relic_id_variant in state.relics:
		var passive = _ensure_dict(data.get_relic(str(relic_id_variant)).get("passive", {}))
		var roll_amount = int(passive.get("turn_start_block_roll_amount", 0))
		var roll_chance = float(passive.get("turn_start_block_roll_chance", 0.0))
		if roll_amount > 0 and roll_chance > 0.0 and rng.randf() <= roll_chance:
			roll_block += roll_amount
	var poke_damage = _relic_bonus_total("turn_start_enemy_damage") + _relic_bonus_total("turn_start_random_enemy_damage")
	if poke_damage > 0 and state.phase == "battle":
		state.log_event("レリック効果が先に走る。")
		_deal_damage("player", "enemy", poke_damage, 1)
		if state.phase != "battle":
			return
	if roll_block > 0:
		_change_block("player", roll_block)
		state.log_event("レリック効果で Block +%d。" % roll_block)

func _apply_relic_hand_cost_adjustments() -> void:
	var reduce_count = _relic_bonus_total("turn_start_random_hand_cost_down")
	if reduce_count <= 0 or state.phase != "battle":
		return
	var hand = _ensure_array(_battle().get("hand", []))
	var candidates = []
	for i in range(hand.size()):
		if int(_ensure_dict(hand[i]).get("cost", -1)) > 0:
			candidates.append(i)
	while reduce_count > 0 and not candidates.is_empty():
		var pick = rng.randi_range(0, candidates.size() - 1)
		var index = int(candidates[pick])
		candidates.remove_at(pick)
		var card = _ensure_dict(hand[index]).duplicate(true)
		card["cost"] = maxi(0, int(card.get("cost", 0)) - 1)
		hand[index] = card
		reduce_count -= 1
		state.log_event("レリック効果で『%s』のコストが 1 下がった。" % str(card.get("name", "カード")))
	_battle()["hand"] = hand

func _apply_relic_battle_end_effects(include_win_effects: bool = false) -> void:
	var heal_amount = _relic_bonus_total("battle_end_heal_add")
	var mp_amount = _relic_bonus_total("battle_end_mp_add")
	if include_win_effects:
		mp_amount += _relic_bonus_total("battle_win_mp_add")
	if heal_amount > 0:
		state.hp = mini(state.max_hp, state.hp + heal_amount)
		state.log_event("レリック効果で HP +%d。" % heal_amount)
	if mp_amount != 0:
		state.mp += mp_amount
		state.log_event("レリック効果で MP %s%d。" % ["+" if mp_amount >= 0 else "", mp_amount])

func _clear_leftover_energy() -> void:
	var battle = _battle()
	var remaining_energy = maxi(0, int(battle.get("energy", 0)))
	var carry_limit = _power_total("carry_energy")
	var carried_energy = 0
	if carry_limit > 0:
		carried_energy = mini(carry_limit, remaining_energy)
		battle["carried_energy"] = carried_energy
	battle["energy"] = 0
	var discarded_energy = maxi(0, remaining_energy - carried_energy)
	if discarded_energy > 0:
		var st_gain = discarded_energy * clampi(state.day, 1, 7)
		state.log_event("未使用エナジー %d。逆流値 +%d。" % [discarded_energy, st_gain])
		_change_st(st_gain)

func _active_powers() -> Array:
	return _ensure_array(_battle().get("active_powers", []))

func _has_active_power(card_id: String) -> bool:
	for card_variant in _active_powers():
		var card = _ensure_dict(card_variant)
		if str(card.get("base_id", card.get("id", ""))) == card_id:
			return true
	return false

func _activate_power(card: Dictionary) -> void:
	var powers = _active_powers()
	powers.append(_sanitize_battle_card(card))
	_battle()["active_powers"] = powers
	state.log_event("パワー『%s』がこの戦闘中発動。" % str(card.get("name", "パワー")))
	var power = _ensure_dict(card.get("power", {}))
	_battle()["energy"] = int(_battle().get("energy", 0)) + int(power.get("on_activate_energy", 0))
	_draw_cards(int(power.get("on_activate_draw", 0)))

func _power_total(key: String) -> int:
	var total = 0
	for card_variant in _active_powers():
		total += int(_ensure_dict(_ensure_dict(card_variant).get("power", {})).get(key, 0))
	return total

func _power_attack_damage_add(card: Dictionary, effect: Dictionary) -> int:
	var total = 0
	if int(_battle().get("attacks_played_this_turn", 0)) == 1:
		total += _power_total("first_attack_damage_add")
	if str(effect.get("target", "")) == "back_enemy" or bool(card.get("can_target_back_row", false)):
		total += _power_total("backline_damage_add")
	return total

func _power_skill_block_add() -> int:
	return _power_total("first_skill_block_add") if int(_battle().get("skills_played_this_turn", 0)) == 1 else 0

func _power_vulnerable_duration_add() -> int:
	var flags = _ensure_dict(_battle().get("power_turn_flags", {}))
	var limit = maxi(0, _power_total("vulnerable_bonus_uses"))
	var used = int(flags.get("vulnerable_bonus_used", 0))
	if used >= limit:
		return 0
	flags["vulnerable_bonus_used"] = used + 1
	_battle()["power_turn_flags"] = flags
	return _power_total("vulnerable_duration_add")

func _handle_power_turn_start(pre_draw_hand_size: int = -1) -> void:
	var extra_draw = _power_total("turn_start_draw")
	var threshold = _power_total("low_hand_threshold")
	var hand_size = pre_draw_hand_size if pre_draw_hand_size >= 0 else _ensure_array(_battle().get("hand", [])).size()
	if threshold > 0 and hand_size <= threshold:
		extra_draw += _power_total("low_hand_draw")
	if extra_draw > 0:
		_draw_cards(extra_draw)

func _handle_power_card_played(card: Dictionary) -> void:
	var flags = _ensure_dict(_battle().get("power_turn_flags", {}))
	var cadence = _power_total("card_cadence")
	if cadence > 0 and int(_battle().get("played_this_turn", 0)) % cadence == 0:
		_draw_cards(_power_total("card_cadence_draw"))
	var skill_cadence = _power_total("skill_cadence")
	if str(card.get("type", "")) == "skill" and skill_cadence > 0 and int(_battle().get("skills_played_this_turn", 0)) % skill_cadence == 0:
		if _power_total("skill_cadence_unlimited") > 0 or not bool(flags.get("skill_cadence_used", false)):
			_draw_cards(_power_total("skill_cadence_draw"))
			flags["skill_cadence_used"] = true
	var block_cadence = _power_total("card_block_cadence")
	if block_cadence > 0 and int(_battle().get("played_this_turn", 0)) >= block_cadence and not bool(flags.get("card_block_used", false)):
		_change_block("player", _power_total("card_block_amount"))
		flags["card_block_used"] = true
	_battle()["power_turn_flags"] = flags
	if ["attack", "skill"].has(str(card.get("type", ""))) and int(card.get("cost", 0)) == 1 and _power_total("repeat_first_one_cost") > 0 and not bool(flags.get("repeat_used", false)):
		flags["repeat_used"] = true
		_battle()["power_turn_flags"] = flags
		state.log_event("『%s』がパワーで反復。" % str(card.get("name", "カード")))
		_apply_battle_effects(_ensure_array(card.get("effects", [])), "player", "enemy", card)

func _handle_power_enemy_defeated() -> void:
	var weak = _power_total("enemy_defeat_all_weak")
	if weak <= 0:
		return
	for index_variant in _living_enemy_indices():
		if _set_current_enemy_index(int(index_variant)):
			_add_status("enemy", "weak", weak)
	_sync_enemy_mirror_from_current()

func _handle_power_player_damaged() -> void:
	var flags = _ensure_dict(_battle().get("power_turn_flags", {}))
	if not bool(flags.get("damage_response_used", false)):
		flags["damage_response_used"] = true
		_battle()["power_turn_flags"] = flags
		var block = _power_total("first_hp_damage_block")
		if block > 0:
			_change_block("player", block)
	if not bool(_battle().get("survival_power_used", false)) and state.hp * 2 <= state.max_hp:
		var survival_block = _power_total("low_hp_once_block")
		if survival_block > 0:
			_change_block("player", survival_block)
			_draw_cards(_power_total("low_hp_once_draw"))
			_battle()["survival_power_used"] = true
	_battle()["power_turn_flags"] = flags

func active_power_summary() -> String:
	var names = []
	for card_variant in _active_powers():
		names.append(str(_ensure_dict(card_variant).get("name", "パワー")))
	return "なし" if names.is_empty() else ", ".join(names)

func _apply_relic_power_play_effects() -> void:
	var battle = _battle()
	var first = not bool(battle.get("relic_power_played", false))
	battle["relic_power_played"] = true
	var block = _relic_bonus_total("power_play_block_add")
	var draw = 0
	if first:
		block += _relic_bonus_total("first_power_play_block_add")
		draw += _relic_bonus_total("first_power_play_draw_add")
	if block > 0:
		_change_block("player", block)
	if draw > 0:
		_draw_cards(draw)
	var damage = _relic_bonus_total("power_play_enemy_damage")
	if damage > 0 and not _living_enemy_indices().is_empty():
		_deal_damage("player", "enemy", damage, 1)
	var heal = _relic_bonus_total("power_play_heal_add")
	if heal > 0:
		_heal_side("player", heal)

func _handle_enemy_power_reactions() -> void:
	var selected = int(_battle().get("selected_enemy_index", 0))
	for index_variant in _living_enemy_indices():
		var index = int(index_variant)
		var enemies = _ensure_array(_battle().get("enemies", []))
		var enemy_state = _ensure_dict(enemies[index])
		var enemy_data = _ensure_dict(enemy_state.get("data", {}))
		for special_variant in _ensure_array(enemy_data.get("specials", [])):
			var special = _ensure_dict(special_variant)
			if str(special.get("id", "")) != "power_reaction":
				continue
			if not _set_current_enemy_index(index):
				continue
			var block = int(special.get("block", 0))
			var pursuit = int(special.get("pursuit", 0))
			if block > 0:
				_change_block("enemy", block)
			if pursuit > 0:
				_add_status("enemy", "pursuit", pursuit)
			var sedate = int(special.get("player_sedate", 0))
			if sedate > 0:
				_add_status("player", "sedate", sedate)
			state.log_event("%s がパワーの発動に反応した。" % _enemy_display_name(_current_enemy_state()))
	if _living_enemy_indices().has(selected):
		_set_current_enemy_index(selected)
	else:
		var living = _living_enemy_indices()
		if not living.is_empty():
			_set_current_enemy_index(int(living[0]))

func _grant_relic(relic_id: String) -> bool:
	if relic_id == "":
		return false
	if state.relics.has(relic_id):
		state.log_event("レリック『%s』は既に持っている。" % data.relic_name(relic_id))
		return false
	var relic = data.get_relic(relic_id)
	var relic_pool = str(relic.get("pool", ""))
	if relic_pool.begins_with("boss_day"):
		for owned_id_variant in state.relics:
			var owned_relic = data.get_relic(str(owned_id_variant))
			if str(owned_relic.get("pool", "")) == relic_pool:
				state.log_event("%sのボスレリックは既に獲得済み。" % relic_pool.trim_prefix("boss_"))
				return false
	state.relics.append(relic_id)
	state.log_event("レリック『%s』を得た。" % str(relic.get("name", relic_id)))
	_apply_effects(_ensure_array(relic.get("on_gain_effects", [])))
	return true

func _normalize_boss_relics_and_energy() -> void:
	if state == null:
		return
	var seen_boss_pools = {}
	var normalized_relics = []
	var normalized_energy = 3
	for relic_id_variant in state.relics:
		var relic_id = str(relic_id_variant)
		var relic = data.get_relic(relic_id)
		var pool = str(relic.get("pool", ""))
		if pool.begins_with("boss_day"):
			if seen_boss_pools.has(pool):
				continue
			seen_boss_pools[pool] = true
		normalized_relics.append(relic_id)
		for effect_variant in _ensure_array(relic.get("on_gain_effects", [])):
			var effect = _ensure_dict(effect_variant)
			if str(effect.get("op", "")) == "base_energy_add":
				normalized_energy += int(effect.get("amount", 0))
	state.relics = normalized_relics
	state.energy = maxi(3, normalized_energy)

func _normalize_completed_book_relics() -> void:
	if state == null:
		return
	for book_id in ["book_sleep", "book_key", "book_mirror"]:
		var complete_flag = "run_%s_complete" % book_id
		if not state.completed_books.has(book_id) and not bool(state.flags.get(complete_flag, false)):
			continue
		var relic_id = str(data.get_book(book_id).get("completion_relic_id", ""))
		if relic_id != "" and not state.relics.has(relic_id):
			state.relics.append(relic_id)

func _normalize_book_progress() -> void:
	if state == null:
		return
	for book_id in ["book_sleep", "book_key", "book_mirror"]:
		if state.completed_books.has(book_id):
			state.book_progress[book_id] = book_reads_required(book_id)
		elif int(state.book_progress.get(book_id, 0)) >= book_reads_required(book_id):
			_complete_book(book_id)

func _relic_bonus_total(key: String) -> int:
	var total = 0
	for relic_id_variant in state.relics:
		var relic = data.get_relic(str(relic_id_variant))
		var passive = _ensure_dict(relic.get("passive", {}))
		total += int(passive.get(key, 0))
	return total

func _relic_bonus_float_total(key: String) -> float:
	var total = 0.0
	for relic_id_variant in state.relics:
		var relic = data.get_relic(str(relic_id_variant))
		var passive = _ensure_dict(relic.get("passive", {}))
		total += float(passive.get(key, 0.0))
	return total

func _is_day_context() -> bool:
	if state.phase == "day" or state.phase == "shop":
		return true
	return state.phase == "event" and (state.pending_return_phase == "day" or state.pending_return_phase == "__fixed_day__")

func _is_tutorial_loop() -> bool:
	return state != null and bool(state.tutorial_mode)

func _content_loop_index() -> int:
	return 1 if _is_tutorial_loop() else state.loop_index

func _tutorial_day_action_locked_reason(action: String) -> String:
	if not _is_tutorial_loop():
		return ""
	match action:
		"book":
			if state.day < 2:
				return "1周目は Day2 から本棚が使える。"
		"shop":
			if state.day < 3:
				return "1周目は Day3 から記録ノートが使える。"
	return ""

func _tutorial_enemy_hp_multiplier(kind: String) -> float:
	if not _is_tutorial_loop():
		return 1.0
	match kind:
		"common":
			return 0.72
		"elite":
			return 0.78
		"boss":
			return 0.82
		"final":
			return 0.9
		_:
			return 1.0

func _upgrade_random_cards(count: int) -> int:
	var upgradable_indices = []
	for i in range(state.deck.size()):
		var card = _ensure_dict(state.deck[i])
		if card.get("upgrade") != null and not bool(card.get("upgraded", false)):
			upgradable_indices.append(i)
	var done = 0
	var result_parts = []
	while done < count and not upgradable_indices.is_empty():
		var pick = rng.randi_range(0, upgradable_indices.size() - 1)
		var deck_index = int(upgradable_indices[pick])
		upgradable_indices.remove_at(pick)
		var before = _ensure_dict(state.deck[deck_index]).duplicate(true)
		var after = data.upgrade_card(before)
		state.deck[deck_index] = after
		result_parts.append(_card_upgrade_result_text(before, after))
		done += 1
	if not result_parts.is_empty():
		state.log_event("強化：%s" % " / ".join(result_parts))
	return done

func _card_upgrade_result_text(before: Dictionary, after: Dictionary) -> String:
	var changes = []
	var before_cost = int(before.get("cost", 0))
	var after_cost = int(after.get("cost", before_cost))
	if before_cost != after_cost:
		changes.append("コスト %d→%d" % [before_cost, after_cost])
	var upgrade = _ensure_dict(before.get("upgrade", {}))
	var explicit_text = str(upgrade.get("text", ""))
	if explicit_text != "" and explicit_text != str(before.get("text", "")):
		changes.append("効果『%s』→『%s』" % [str(before.get("text", "")), explicit_text])
	else:
		_append_effect_upgrade_changes(changes, _ensure_array(before.get("effects", [])), _ensure_array(after.get("effects", [])))
		_append_power_upgrade_changes(changes, _ensure_dict(before.get("power", {})), _ensure_dict(after.get("power", {})))
	if changes.is_empty():
		changes.append("効果内容を強化")
	return "『%s』→『%s』（%s）" % [
		str(before.get("name", "Unknown")),
		str(after.get("name", "Unknown")),
		"、".join(changes)
	]

func _append_effect_upgrade_changes(changes: Array, before_effects: Array, after_effects: Array) -> void:
	var compare_count = mini(before_effects.size(), after_effects.size())
	for index in range(compare_count):
		var before_effect = _ensure_dict(before_effects[index])
		var after_effect = _ensure_dict(after_effects[index])
		var label = _upgrade_effect_label(after_effect)
		for value_key in ["amount", "stacks", "turns", "count", "times"]:
			if not before_effect.has(value_key) and not after_effect.has(value_key):
				continue
			var before_value = int(before_effect.get(value_key, 0))
			var after_value = int(after_effect.get(value_key, before_value))
			if before_value == after_value:
				continue
			var suffix = "回数" if value_key == "times" or value_key == "count" else ""
			changes.append("%s%s %d→%d" % [label, suffix, before_value, after_value])
		var before_meta = _ensure_dict(before_effect.get("meta", {}))
		var after_meta = _ensure_dict(after_effect.get("meta", {}))
		for meta_key_variant in after_meta.keys():
			var meta_key = str(meta_key_variant)
			if typeof(after_meta.get(meta_key)) != TYPE_INT and typeof(after_meta.get(meta_key)) != TYPE_FLOAT:
				continue
			var before_meta_value = int(before_meta.get(meta_key, 0))
			var after_meta_value = int(after_meta.get(meta_key, before_meta_value))
			if before_meta_value != after_meta_value:
				changes.append("%s %d→%d" % [label, before_meta_value, after_meta_value])
	if before_effects.size() != after_effects.size():
		changes.append("効果数 %d→%d" % [before_effects.size(), after_effects.size()])

func _append_power_upgrade_changes(changes: Array, before_power: Dictionary, after_power: Dictionary) -> void:
	for key_variant in after_power.keys():
		var key = str(key_variant)
		if key == "unique":
			continue
		var before_value = int(before_power.get(key, 0))
		var after_value = int(after_power.get(key, before_value))
		if before_value != after_value:
			changes.append("%s %d→%d" % [_upgrade_power_label(key), before_value, after_value])

func _upgrade_effect_label(effect: Dictionary) -> String:
	var op = str(effect.get("op", "効果"))
	if op == "status_add":
		return {"weak": "弱体", "vulnerable": "脆弱", "sedate": "鎮静"}.get(str(effect.get("status", "")), "状態付与")
	if op == "buff_add":
		return {
			"next_turn_draw_add": "次ターンドロー",
			"next_turn_energy_add": "次ターンEN"
		}.get(str(effect.get("buff_id", "")), "バフ")
	return {
		"hp_damage": "ダメージ",
		"block_add": "ブロック",
		"draw": "ドロー",
		"energy_add": "EN",
		"hp_heal": "HP回復",
		"status_remove": "状態解除",
		"hand_discard_random": "手札破棄"
	}.get(op, op)

func _upgrade_power_label(key: String) -> String:
	return {
		"first_attack_damage_add": "最初の攻撃ダメージ",
		"first_skill_block_add": "最初のスキルブロック",
		"turn_start_draw": "ターン開始ドロー",
		"carry_energy": "EN持ち越し",
		"base_energy_add": "基礎EN",
		"card_block_amount": "獲得ブロック",
		"low_hp_once_block": "低HP時ブロック",
		"low_hp_once_draw": "低HP時ドロー"
	}.get(key, key)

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

func _has_relic(relic_id: String) -> bool:
	return relic_id != "" and state.relics.has(relic_id)

func _add_escape_score(amount: int, message: String = "") -> void:
	if amount <= 0:
		return
	state.escape_score += amount
	if message != "":
		state.log_event("%s Escape +%d。" % [message, amount])
	else:
		state.log_event("Escape +%d。" % amount)

func _apply_backflow_pressure(amount: int) -> void:
	if amount == 0:
		return
	var st_amount = amount * max(1, int(data.backflow_events.get("pressure_to_st_multiplier", 6)))
	_change_st(st_amount)
	state.log_event("逆流圧 %s%d。逆流値 %s%d。" % [
		"+" if amount >= 0 else "",
		amount,
		"+" if st_amount >= 0 else "",
		st_amount
	])

func _change_st(amount: int) -> void:
	state.st = maxi(0, state.st + amount)
	state.log_event("逆流値 %s%d。" % ["+" if amount >= 0 else "", amount])
	while state.st >= 100:
		state.st -= 100
		state.backflow_total_count += 1
		if state.phase == "battle":
			_battle()["pending_backflow_count"] = int(_battle().get("pending_backflow_count", 0)) + 1
		else:
			state.pending_backflow_count += 1
			state.log_event("逆流が次の戦闘に予約された。予約 ×%d。" % state.pending_backflow_count)

func _resolve_pending_backflows() -> void:
	var count = maxi(0, state.pending_backflow_count)
	state.pending_backflow_count = 0
	for _i in range(count):
		enqueue_backflow_roll()

func _request_backflow_roll() -> void:
	state.backflow_total_count += 1
	if state.phase == "battle":
		_battle()["pending_backflow_count"] = int(_battle().get("pending_backflow_count", 0)) + 1
	else:
		state.pending_backflow_count += 1
		state.log_event("逆流が次の戦闘に予約された。予約 ×%d。" % state.pending_backflow_count)

func _flush_battle_backflows() -> void:
	if state.phase != "battle":
		return
	var count = maxi(0, int(_battle().get("pending_backflow_count", 0)))
	_battle()["pending_backflow_count"] = 0
	for _i in range(count):
		enqueue_backflow_roll()

func _mark_backflow_result(message: String) -> void:
	state.backflow_trigger_serial += 1
	state.last_backflow_result = message
	state.log_event("逆流: %s" % message)

func _change_distortion(amount: int, reason: String = "") -> void:
	if amount == 0:
		return
	state.distortion = maxi(0, state.distortion + amount)
	if amount > 0:
		state.log_event("%s%s" % [reason + " " if reason != "" else "", "現実感が少し歪んだ。"])
	else:
		state.log_event("%s%s" % [reason + " " if reason != "" else "", "呼吸が整い、歪みが少し引いた。"])

func _apply_enemy_distortion_risk(enemy: Dictionary) -> void:
	var chance = float(enemy.get("distortion_on_win_chance", 0.0))
	var amount = int(enemy.get("distortion_on_win_amount", 0))
	if chance <= 0.0 or amount <= 0:
		return
	if rng.randf() > chance:
		return
	_change_distortion(amount, "%s の残滓が残った。" % str(enemy.get("name", "敵")))

func enqueue_backflow_roll() -> void:
	var day_key = _backflow_day_key()
	state.log_event("溢れ出た記憶で頭が割れるように痛い……")
	var weights = _ensure_dict(_ensure_dict(data.backflow_events.get("day_weights", {})).get(day_key, {}))
	if weights.is_empty():
		return
	var roll = _weighted_key(weights)
	match roll:
		"mp_leak":
			var mp_amounts = _ensure_array(_ensure_dict(data.backflow_events.get("mp_leak_amount_by_day", {})).get(day_key, [1]))
			var amount = int(mp_amounts[rng.randi_range(0, mp_amounts.size() - 1)])
			state.mp = maxi(0, state.mp - amount)
			_mark_backflow_result("思考が削れ、MP -%d。" % amount)
		"vulnerable":
			_add_status("player", "vulnerable", 2)
			_mark_backflow_result("呼吸が乱れた。脆弱 +2。")
		"weak":
			_add_status("player", "weak", 2)
			_mark_backflow_result("手が震える。弱体 +2。")
		"sedate":
			_add_status("player", "sedate", 1)
			_mark_backflow_result("思考が止まる。次ターンのエナジー -1。")
		"combat_curse":
			var curse_id = data.random_curse_id(rng)
			if curse_id != "":
				var configured_counts = _ensure_array(_ensure_dict(data.backflow_events.get("curse_counts_by_day", {})).get(day_key, [1]))
				var curse_count = 1
				if not configured_counts.is_empty():
					curse_count = maxi(1, int(configured_counts[rng.randi_range(0, configured_counts.size() - 1)]))
				_add_battle_card(curse_id, "discard", false, curse_count)
				_mark_backflow_result("ノイズが混ざり、一時的な呪いが捨て札に%d枚加わった。" % curse_count)

func _prime_battle_special_state() -> void:
	if _battle_has_special("corridor_loop"):
		_battle()["corridor_loop_active"] = true
		_battle()["corridor_section_index"] = 0

func _battle_has_special(special_id: String) -> bool:
	for special_variant in _active_enemy_specials():
		if str(_ensure_dict(special_variant).get("id", "")) == special_id:
			return true
	return false

func _handle_player_card_specials(card: Dictionary) -> void:
	if state.phase != "battle":
		return
	if not _card_deals_damage(card):
		return
	for special_variant in _active_enemy_specials():
		var special = _ensure_dict(special_variant)
		if str(special.get("id", "")) != "reflect_charge":
			continue
		var amount = int(special.get("charge_on_attack", 0))
		if _card_has_tag(card, "memory"):
			amount += int(special.get("extra_on_memory", 0))
		if amount > 0:
			_add_status("enemy", "reflect", amount)
			state.log_event("鏡面に反射チャージ %d。" % amount)

func _apply_enemy_action_specials(action_id: String) -> void:
	if action_id == "":
		return
	for special_variant in _active_enemy_specials():
		var special = _ensure_dict(special_variant)
		match str(special.get("id", "")):
			"reflect_charge":
				if action_id.ends_with("release"):
					var damage = _reflect_release_damage(special)
					if damage > 0:
						state.log_event("溜め込まれた反射が弾ける。")
						_deal_damage("enemy", "player", damage, 1)

func _apply_enemy_damage_reduction(amount: int) -> int:
	if not bool(_battle().get("corridor_loop_active", false)):
		return amount
	for special_variant in _active_enemy_specials():
		var special = _ensure_dict(special_variant)
		if str(special.get("id", "")) == "corridor_loop":
			return maxi(0, int(floor(float(amount) * (1.0 - float(special.get("dr_pct", 0.0))))))
	return amount

func _apply_player_damage_modifiers(amount: int) -> int:
	var multiplier = 1.0
	var buffs = _buff_map("player")
	if buffs.has("damage_taken_mul"):
		multiplier *= float(_ensure_dict(buffs["damage_taken_mul"]).get("mul", 1.0))
	var adjusted = maxi(0, int(round(float(amount) * multiplier)))
	var first_hit_reduction = _relic_bonus_total("first_hit_damage_reduction")
	if first_hit_reduction > 0 and not bool(_battle().get("first_hit_reduction_used", false)):
		adjusted = maxi(0, adjusted - first_hit_reduction)
		_battle()["first_hit_reduction_used"] = true
		if adjusted < amount:
			state.log_event("レリック効果で被ダメージ -%d。" % first_hit_reduction)
	return adjusted

func _expire_start_of_player_turn_buffs() -> void:
	var buffs = _buff_map("player")
	if buffs.has("damage_taken_mul"):
		buffs.erase("damage_taken_mul")
		_set_buff_map("player", buffs)

func _queue_card_after_combat_effects(card: Dictionary) -> void:
	var queued = _ensure_array(_battle().get("after_combat_effects", []))
	for effect in _ensure_array(card.get("after_combat_effects", [])):
		queued.append(_ensure_dict(effect).duplicate(true))
	_battle()["after_combat_effects"] = queued

func _apply_after_combat_effects(battle_snapshot: Dictionary) -> void:
	var effects = _ensure_array(battle_snapshot.get("after_combat_effects", []))
	if effects.is_empty():
		return
	state.log_event("戦闘後の余波が残る。")
	_apply_effects(effects)

func _record_player_damage_history() -> void:
	var battle = _battle()
	battle["special_cycle_turns"] = int(battle.get("special_cycle_turns", 0)) + 1
	var history = _ensure_array(battle.get("player_damage_history", []))
	history.append(int(battle.get("turn_player_damage", 0)))
	battle["player_damage_history"] = history

func _trim_player_damage_history() -> void:
	var max_window = 1
	for special_variant in _active_enemy_specials():
		var special = _ensure_dict(special_variant)
		max_window = maxi(max_window, int(special.get("window", 1)))
	var history = _ensure_array(_battle().get("player_damage_history", []))
	while history.size() > max_window:
		history.remove_at(0)
	_battle()["player_damage_history"] = history

func _recent_player_damage(window: int) -> int:
	var history = _ensure_array(_battle().get("player_damage_history", []))
	var total = 0
	for i in range(maxi(0, history.size() - window), history.size()):
		total += int(history[i])
	return total

func _check_damage_window_special(special: Dictionary, label: String) -> void:
	var cycle = maxi(1, int(special.get("cycle", special.get("window", 1))))
	var elapsed = int(_battle().get("special_cycle_turns", 0))
	if elapsed <= 0 or elapsed % cycle != 0:
		return
	var window = maxi(1, int(special.get("window", 1)))
	var total = _recent_player_damage(window)
	var required = int(special.get("damage_req", 0))
	if total >= required:
		state.log_event("%sの節目を押し切った。(%d/%d)" % [label, total, required])
		return
	state.log_event("%sを押し返せず、反動を受けた。(%d/%d)" % [label, total, required])
	_apply_effects(_ensure_array(special.get("fail_effects", [])))

func _update_corridor_loop_after_turn() -> void:
	if not bool(_battle().get("corridor_loop_active", false)):
		return
	for special_variant in _active_enemy_specials():
		var special = _ensure_dict(special_variant)
		if str(special.get("id", "")) != "corridor_loop":
			continue
		if int(_battle().get("turn_player_damage", 0)) >= int(special.get("remove_if_turn_damage_ge", 999)):
			_battle()["corridor_loop_active"] = false
			state.log_event("廊下の反復が解け、出口が見えた。")
			return
		var sections = _ensure_array(special.get("sections", []))
		if not sections.is_empty():
			_battle()["corridor_section_index"] = (int(_battle().get("corridor_section_index", 0)) + 1) % sections.size()
		return

func _apply_card_locking_turn_start() -> void:
	for special_variant in _active_enemy_specials():
		var special = _ensure_dict(special_variant)
		if str(special.get("id", "")) != "card_locking":
			continue
		var turn = int(_battle().get("turn", 1))
		var every = maxi(1, int(special.get("lock_every", 1)))
		if turn % every != 0:
			return
		var lock_count = int(special.get("lock_count", 1))
		var hand = _ensure_array(_battle().get("hand", []))
		var candidates = []
		for i in range(hand.size()):
			if not bool(_ensure_dict(hand[i]).get("locked", false)):
				candidates.append(i)
		for _i in range(mini(lock_count, candidates.size())):
			var pick = rng.randi_range(0, candidates.size() - 1)
			var hand_index = int(candidates[pick])
			candidates.remove_at(pick)
			var card = _ensure_dict(hand[hand_index]).duplicate(true)
			card["locked"] = true
			hand[hand_index] = card
		_battle()["hand"] = hand
		if lock_count > 0:
			state.log_event("鍵束の音で手札が封鎖された。")
		return

func _try_unlock_locked_cards_from_block() -> void:
	for special_variant in _active_enemy_specials():
		var special = _ensure_dict(special_variant)
		if str(special.get("id", "")) != "card_locking":
			continue
		var requirement = maxi(1, int(special.get("unlock_block_req", 1)))
		var unlock_count = maxi(1, int(special.get("unlock_count", 1)))
		var available_tiers = int(floor(float(int(_battle().get("player_block", 0))) / float(requirement)))
		var used_tiers = int(_battle().get("lock_unlock_tiers_used", 0))
		if available_tiers <= used_tiers:
			return
		var to_unlock = (available_tiers - used_tiers) * unlock_count
		var unlocked = _unlock_locked_cards(to_unlock)
		if unlocked > 0:
			_battle()["lock_unlock_tiers_used"] = used_tiers + (available_tiers - used_tiers)
			state.log_event("呼吸を整えて封鎖をこじ開けた。")
		return

func _unlock_locked_cards(count: int) -> int:
	var hand = _ensure_array(_battle().get("hand", []))
	var unlocked = 0
	for i in range(hand.size()):
		if unlocked >= count:
			break
		var card = _ensure_dict(hand[i])
		if not bool(card.get("locked", false)):
			continue
		var updated = card.duplicate(true)
		updated.erase("locked")
		hand[i] = updated
		unlocked += 1
	_battle()["hand"] = hand
	return unlocked

func _reflect_release_damage(special: Dictionary) -> int:
	var charges = _status_value("enemy", "reflect")
	if charges <= 0:
		return 0
	var damage = mini(int(special.get("dmg_cap", 30)), charges * int(special.get("dmg_per_charge", 3)))
	var keep = maxi(0, charges - maxi(1, int(special.get("release_every", 1))))
	if keep > 0:
		var statuses = _status_map("enemy")
		statuses["reflect"] = keep
		_set_status_map("enemy", statuses)
	else:
		_remove_status("enemy", "reflect")
	return damage

func _special_intent_parts(action_id: String) -> Array:
	var parts = []
	for special_variant in _active_enemy_specials():
		var special = _ensure_dict(special_variant)
		match str(special.get("id", "")):
			"reflect_charge":
				if action_id.ends_with("release"):
					var damage = _reflect_preview_damage(special)
					if damage > 0:
						parts.append("%d dmg" % damage)
			"card_locking":
				if action_id.find("lock") >= 0:
					parts.append("Lock %d" % int(special.get("lock_count", 1)))
	return parts

func _reflect_preview_damage(special: Dictionary) -> int:
	var charges = _status_value("enemy", "reflect")
	if charges <= 0:
		return 0
	return mini(int(special.get("dmg_cap", 30)), charges * int(special.get("dmg_per_charge", 3)))

func _battle_special_summary() -> String:
	if state.phase != "battle":
		return "なし"
	var parts = []
	if bool(_battle().get("corridor_loop_active", false)):
		parts.append("corridor DR")
	var locked = 0
	for card_variant in _ensure_array(_battle().get("hand", [])):
		if bool(_ensure_dict(card_variant).get("locked", false)):
			locked += 1
	if locked > 0:
		parts.append("locked:%d" % locked)
	var reflect = _status_value("enemy", "reflect")
	if reflect > 0:
		parts.append("reflect:%d" % reflect)
	var recent = _ensure_array(_battle().get("player_damage_history", []))
	if not recent.is_empty():
		parts.append("recent_dmg:%s" % JSON.stringify(recent))
	return "なし" if parts.is_empty() else ", ".join(parts)

func _card_has_tag(card: Dictionary, tag: String) -> bool:
	return _ensure_array(card.get("tags", [])).has(tag)

func _card_deals_damage(card: Dictionary) -> bool:
	for effect_variant in _ensure_array(card.get("effects", [])):
		if str(_ensure_dict(effect_variant).get("op", "")) == "hp_damage":
			return true
	return false

func _sanitize_battle_card(card_variant) -> Dictionary:
	var card = _ensure_dict(card_variant).duplicate(true)
	card.erase("locked")
	return card

func _queue_pending_enemy_warp(warp: Dictionary) -> void:
	if warp.is_empty():
		return
	state.pending_enemy_warps.append(_normalize_enemy_warp(warp))
	state.pending_enemy_warp = _ensure_dict(state.pending_enemy_warps[0]).duplicate(true)

func _consume_pending_enemy_warp() -> Dictionary:
	if state.pending_enemy_warps.is_empty() and not state.pending_enemy_warp.is_empty():
		state.pending_enemy_warps.append(state.pending_enemy_warp.duplicate(true))
	var warp = {}
	if not state.pending_enemy_warps.is_empty():
		warp = _ensure_dict(state.pending_enemy_warps.pop_front()).duplicate(true)
	state.pending_enemy_warp = _ensure_dict(state.pending_enemy_warps[0]).duplicate(true) if not state.pending_enemy_warps.is_empty() else {}
	return warp

func _clear_pending_enemy_warps() -> void:
	state.pending_enemy_warp = {}
	state.pending_enemy_warps = []

func _queue_pending_forced_event(event_id: String) -> void:
	if event_id == "":
		return
	state.pending_forced_events.append(event_id)
	state.pending_forced_event_id = str(state.pending_forced_events[0])

func _consume_pending_forced_event() -> String:
	if state.pending_forced_events.is_empty() and state.pending_forced_event_id != "":
		state.pending_forced_events.append(state.pending_forced_event_id)
	var event_id = ""
	if not state.pending_forced_events.is_empty():
		event_id = str(state.pending_forced_events.pop_front())
	state.pending_forced_event_id = str(state.pending_forced_events[0]) if not state.pending_forced_events.is_empty() else ""
	return event_id

func _clear_pending_forced_events() -> void:
	state.pending_forced_event_id = ""
	state.pending_forced_events = []

func _backflow_day_key() -> String:
	return str(clampi(state.day, 1, 7))

func _backflow_forced_events_for_day(day_key: String) -> Array:
	var by_day = _ensure_dict(data.backflow_events.get("forced_events_by_day", {}))
	var ids = _ensure_array(by_day.get(day_key, []))
	if ids.is_empty():
		return _ensure_array(data.backflow_events.get("forced_events", []))
	return ids

func _trigger_backflow_forced_event(event_id: String, prefix: String = "逆流") -> void:
	var resolution = _ensure_dict(_ensure_dict(data.backflow_events.get("forced_event_resolutions", {})).get(event_id, {}))
	var title = str(resolution.get("title", event_id))
	var text = str(resolution.get("text", ""))
	state.log_event("%sイベント: %s" % [prefix, title])
	if text != "":
		state.log_event(text)
	_apply_effects(_ensure_array(resolution.get("effects", [])))

func _normalize_enemy_warp(warp: Dictionary) -> Dictionary:
	var result = warp.duplicate(true)
	if result.has("hp_mul") and not result.has("block"):
		result["block"] = maxi(0, int(round((float(result.get("hp_mul", 1.0)) - 1.0) * 100.0)))
	if result.has("str") and not result.has("fury"):
		result["fury"] = int(result.get("str", 0))
	result.erase("hp_mul")
	result.erase("str")
	return result

func _enemy_warp_text(warp: Dictionary) -> String:
	var parts = []
	var block = int(warp.get("block", 0))
	var fury = int(warp.get("fury", 0))
	var reflect = int(warp.get("reflect", 0))
	if block > 0:
		parts.append("防御 +%d" % block)
	if fury > 0:
		parts.append("怒気 +%d" % fury)
	if reflect > 0:
		parts.append("反射 +%d" % reflect)
	return "なし" if parts.is_empty() else ", ".join(parts)

func _apply_pending_enemy_warp_to_battle(warp: Dictionary) -> void:
	var normalized = _normalize_enemy_warp(warp)
	if normalized.is_empty():
		return
	var block = int(normalized.get("block", 0))
	var fury = int(normalized.get("fury", 0))
	var reflect = int(normalized.get("reflect", 0))
	for index_variant in _living_enemy_indices():
		if _set_current_enemy_index(int(index_variant)):
			if block > 0:
				_change_block("enemy", block)
			if fury > 0:
				_add_status("enemy", "fury", fury)
			if reflect > 0:
				_add_status("enemy", "reflect", reflect)
	state.log_event("逆流の歪みが敵に乗った。%s" % _enemy_warp_text(normalized))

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

func _battle() -> Dictionary:
	return state.battle

func select_enemy_target(index: int) -> void:
	if state.phase != "battle":
		return
	if _set_current_enemy_index(index):
		state.log_event("対象を %s に変えた。" % _enemy_display_name(_current_enemy_state()))
		_update_enemy_intent()

func enemy_target_blocked_reason(index: int, card: Dictionary = {}) -> String:
	if state.phase != "battle":
		return ""
	var enemies = _ensure_array(_battle().get("enemies", []))
	if index < 0 or index >= enemies.size():
		return "対象が不正。"
	var enemy_state = _ensure_dict(enemies[index])
	if not bool(enemy_state.get("alive", true)) or int(enemy_state.get("hp", 0)) <= 0:
		return "その敵はもう倒れている。"
	if bool(enemy_state.get("taunt", false)):
		return ""
	if _living_taunt_enemy_indices().size() > 0 and not bool(enemy_state.get("taunt", false)):
		return "挑発中の敵がいる。"
	if str(enemy_state.get("row", "")) == "back" and _front_row_guard_active() and not _card_can_target_back_row(card):
		return "前列が道を塞いでいる。後列へ届くカードが必要。"
	return ""

func _card_target_blocked_reason(card: Dictionary) -> String:
	if not _card_uses_selected_enemy_target(card):
		return ""
	return enemy_target_blocked_reason(_current_enemy_index(), card)

func _card_uses_selected_enemy_target(card: Dictionary) -> bool:
	for effect_variant in _ensure_array(card.get("effects", [])):
		var effect = _ensure_dict(effect_variant)
		if str(effect.get("target", "target")) == "target" and _resolve_target_side(effect, "player", "enemy") == "enemy":
			return true
	return false

func _card_can_target_back_row(card: Dictionary) -> bool:
	if bool(card.get("can_target_back_row", false)):
		return true
	for effect_variant in _ensure_array(card.get("effects", [])):
		var effect = _ensure_dict(effect_variant)
		if bool(effect.get("can_target_back_row", false)) or str(effect.get("target", "")) == "back_enemy":
			return true
	return false

func _front_row_guard_active() -> bool:
	return not _living_enemy_indices_in_row("front").is_empty()

func _living_taunt_enemy_indices() -> Array:
	var result = []
	var enemies = _ensure_array(_battle().get("enemies", []))
	for i in range(enemies.size()):
		var enemy_state = _ensure_dict(enemies[i])
		if bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0 and bool(enemy_state.get("taunt", false)):
			result.append(i)
	return result

func _living_enemy_indices() -> Array:
	var result = []
	var enemies = _ensure_array(_battle().get("enemies", []))
	for i in range(enemies.size()):
		var enemy_state = _ensure_dict(enemies[i])
		if bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0:
			result.append(i)
	return result

func _current_enemy_index() -> int:
	var living = _living_enemy_indices()
	if living.is_empty():
		return -1
	var selected = int(_battle().get("selected_enemy_index", living[0]))
	if living.has(selected):
		return selected
	_battle()["selected_enemy_index"] = int(living[0])
	return int(living[0])

func _current_enemy_state() -> Dictionary:
	var index = _current_enemy_index()
	var enemies = _ensure_array(_battle().get("enemies", []))
	if index < 0 or index >= enemies.size():
		return {}
	return _ensure_dict(enemies[index])

func _set_current_enemy_index(index: int) -> bool:
	var enemies = _ensure_array(_battle().get("enemies", []))
	if index < 0 or index >= enemies.size():
		return false
	var enemy_state = _ensure_dict(enemies[index])
	if not bool(enemy_state.get("alive", true)) or int(enemy_state.get("hp", 0)) <= 0:
		return false
	var previous_index = int(_battle().get("selected_enemy_index", -1))
	if previous_index >= 0 and previous_index != index:
		_write_enemy_mirror_to_current()
	_battle()["selected_enemy_index"] = index
	_sync_enemy_mirror_from_current()
	return true

func _sync_enemy_mirror_from_current() -> void:
	var current = _current_enemy_state()
	if current.is_empty():
		return
	_battle()["enemy"] = _ensure_dict(current.get("data", {})).duplicate(true)
	_battle()["enemy_max_hp"] = int(current.get("max_hp", 0))
	_battle()["enemy_hp"] = int(current.get("hp", 0))
	_battle()["enemy_block"] = int(current.get("block", 0))
	_battle()["enemy_statuses"] = _ensure_dict(current.get("statuses", {})).duplicate(true)
	_battle()["enemy_buffs"] = _ensure_dict(current.get("buffs", {})).duplicate(true)
	_battle()["enemy_pattern_index"] = int(current.get("pattern_index", 0))
	_battle()["enemy_phase_index"] = int(current.get("phase_index", 0))
	_battle()["phase_name"] = str(current.get("phase_name", ""))

func _write_enemy_mirror_to_current() -> void:
	var index = int(_battle().get("selected_enemy_index", -1))
	if index < 0:
		return
	var enemies = _ensure_array(_battle().get("enemies", []))
	if index >= enemies.size():
		return
	var current = _ensure_dict(enemies[index])
	current["data"] = _ensure_dict(_battle().get("enemy", {})).duplicate(true)
	current["max_hp"] = int(_battle().get("enemy_max_hp", current.get("max_hp", 0)))
	current["hp"] = int(_battle().get("enemy_hp", current.get("hp", 0)))
	current["block"] = int(_battle().get("enemy_block", current.get("block", 0)))
	current["statuses"] = _ensure_dict(_battle().get("enemy_statuses", {})).duplicate(true)
	current["buffs"] = _ensure_dict(_battle().get("enemy_buffs", {})).duplicate(true)
	current["pattern_index"] = int(_battle().get("enemy_pattern_index", current.get("pattern_index", 0)))
	current["phase_index"] = int(_battle().get("enemy_phase_index", current.get("phase_index", 0)))
	current["phase_name"] = str(_battle().get("phase_name", current.get("phase_name", "")))
	current["alive"] = int(current.get("hp", 0)) > 0
	enemies[index] = current
	_battle()["enemies"] = enemies

func _for_each_living_enemy(callable: Callable) -> void:
	var indices = _living_enemy_indices()
	for index_variant in indices:
		if state.phase != "battle":
			return
		if _set_current_enemy_index(int(index_variant)):
			callable.call(int(index_variant))
	_sync_enemy_mirror_from_current()

func _enemy_group_name() -> String:
	var names = []
	for enemy_state_variant in _ensure_array(_battle().get("enemies", [])):
		var enemy_state = _ensure_dict(enemy_state_variant)
		names.append(_enemy_display_name(enemy_state))
	return " / ".join(names)

func _enemy_display_name(enemy_state: Dictionary) -> String:
	var enemy = _ensure_dict(enemy_state.get("data", {}))
	return "%s: %s" % [
		_enemy_row_label(str(enemy_state.get("row", ""))),
		str(enemy.get("name", "敵"))
	]

func _status_map(side: String) -> Dictionary:
	if side == "enemy":
		_sync_enemy_mirror_from_current()
	return _ensure_dict(_battle().get("%s_statuses" % side, {}))

func _apply_effect_to_enemy_group(effect: Dictionary, actor_side: String, default_target_side: String, card: Dictionary = {}) -> void:
	var indices = _enemy_indices_for_target_rule(str(effect.get("target", "")), card)
	if indices.is_empty():
		return
	if actor_side == "player":
		state.log_event("対象ルール %s: %s" % [str(effect.get("target", "")), _enemy_names_for_indices(indices)])
	var single = effect.duplicate(true)
	single["target"] = "target"
	for index_variant in indices:
		if state.phase != "battle":
			return
		if _set_current_enemy_index(int(index_variant)):
			_apply_battle_effect(single, actor_side, default_target_side, card)
	_sync_enemy_mirror_from_current()

func _enemy_indices_for_target_rule(target_rule: String, card: Dictionary = {}) -> Array:
	var living = _living_enemy_indices()
	if living.is_empty():
		return []
	match target_rule:
		"front_enemy":
			return _living_enemy_indices_in_row(_frontmost_living_enemy_row())
		"same_row":
			var current = _current_enemy_state()
			var row = str(current.get("row", _frontmost_living_enemy_row()))
			return _living_enemy_indices_in_row(row)
		"back_enemy":
			return _living_enemy_indices_in_row("back")
		"lowest_hp_enemy":
			return [_enemy_index_lowest_hp(living)]
		"highest_attack_enemy":
			return [_enemy_index_highest_attack(living)]
		_:
			return []

func _frontmost_living_enemy_row() -> String:
	for row in ["front", "back"]:
		if not _living_enemy_indices_in_row(row).is_empty():
			return row
	return "front"

func _living_enemy_indices_in_row(row: String) -> Array:
	var result = []
	var enemies = _ensure_array(_battle().get("enemies", []))
	for i in range(enemies.size()):
		var enemy_state = _ensure_dict(enemies[i])
		if bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0 and str(enemy_state.get("row", "")) == row:
			result.append(i)
	return result

func _enemy_index_lowest_hp(indices: Array) -> int:
	var best = int(indices[0])
	var best_hp = 999999
	var enemies = _ensure_array(_battle().get("enemies", []))
	for index_variant in indices:
		var index = int(index_variant)
		var hp = int(_ensure_dict(enemies[index]).get("hp", 0))
		if hp < best_hp:
			best = index
			best_hp = hp
	return best

func _enemy_index_highest_attack(indices: Array) -> int:
	var best = int(indices[0])
	var best_attack = -1
	var enemies = _ensure_array(_battle().get("enemies", []))
	for index_variant in indices:
		var index = int(index_variant)
		var enemy_state = _ensure_dict(enemies[index])
		var attack = _enemy_attack_estimate(_ensure_dict(enemy_state.get("data", {})))
		if attack > best_attack:
			best = index
			best_attack = attack
	return best

func _enemy_attack_estimate(enemy: Dictionary) -> int:
	var best = 0
	for action_variant in _ensure_dict(enemy.get("actions", {})).values():
		var action = _ensure_dict(action_variant)
		var total = 0
		for effect_variant in _ensure_array(action.get("effects", [])):
			var effect = _ensure_dict(effect_variant)
			if str(effect.get("op", "")) == "hp_damage":
				total += int(effect.get("amount", 0)) * int(effect.get("times", 1))
			best = maxi(best, total)
	return best

func _card_target_debug_text(card: Dictionary) -> String:
	var rules = []
	for effect_variant in _ensure_array(card.get("effects", [])):
		var effect = _ensure_dict(effect_variant)
		var target = str(effect.get("target", card.get("target", "")))
		if target == "":
			continue
		if not rules.has(target):
			rules.append(target)
	var selected = _current_enemy_state()
	var selected_text = _enemy_display_name(selected) if not selected.is_empty() else "なし"
	return "target=%s role=%s selected=%s" % [
		"/".join(rules) if not rules.is_empty() else str(card.get("target", "none")),
		str(card.get("role", "none")),
		selected_text
	]

func _enemy_names_for_indices(indices: Array) -> String:
	var enemies = _ensure_array(_battle().get("enemies", []))
	var names = []
	for index_variant in indices:
		var index = int(index_variant)
		if index >= 0 and index < enemies.size():
			names.append(_enemy_display_name(_ensure_dict(enemies[index])))
	return ", ".join(names) if not names.is_empty() else "なし"

func _set_status_map(side: String, value: Dictionary) -> void:
	_battle()["%s_statuses" % side] = value
	if side == "enemy":
		_write_enemy_mirror_to_current()

func _buff_map(side: String) -> Dictionary:
	if side == "enemy":
		_sync_enemy_mirror_from_current()
	return _ensure_dict(_battle().get("%s_buffs" % side, {}))

func _set_buff_map(side: String, value: Dictionary) -> void:
	_battle()["%s_buffs" % side] = value
	if side == "enemy":
		_write_enemy_mirror_to_current()

func _resolve_target_side(effect: Dictionary, actor_side: String, default_target_side: String) -> String:
	var target = str(effect.get("target", ""))
	match target:
		"actor":
			return actor_side
		"target":
			return default_target_side
		"all_enemies":
			return default_target_side
		"none":
			return ""
		_:
			return default_target_side if actor_side == "enemy" else actor_side

func _status_summary(side: String) -> String:
	var statuses = _status_map(side)
	var buffs = _buff_map(side)
	var parts = []
	for key in statuses.keys():
		parts.append("%s:%d" % [str(key), int(statuses[key])])
	for key in buffs.keys():
		var buff = _ensure_dict(buffs[key])
		if buff.has("mul"):
			parts.append("%s:%.2fx" % [str(key), float(buff.get("mul", 1.0))])
		else:
			parts.append("%s:%d" % [str(key), int(buff.get("amount", 0))])
	parts.sort()
	return "なし" if parts.is_empty() else ", ".join(parts)

func _status_summary_for_ui(side: String) -> String:
	var statuses = _status_map(side)
	var buffs = _buff_map(side)
	var parts = []
	for key in statuses.keys():
		parts.append("%s:%d" % [_status_label_for_ui(str(key)), int(statuses[key])])
	for key in buffs.keys():
		var buff = _ensure_dict(buffs[key])
		var label = _status_label_for_ui(str(key))
		if buff.has("mul"):
			parts.append("%s:%.2fx" % [label, float(buff.get("mul", 1.0))])
		else:
			parts.append("%s:%d" % [label, int(buff.get("amount", 0))])
	parts.sort()
	return "なし" if parts.is_empty() else ", ".join(parts)

func _status_label_for_ui(status_id: String) -> String:
	match status_id:
		"weak":
			return "弱体"
		"vulnerable":
			return "脆弱"
		"sedate":
			return "鎮静"
		"reflect":
			return "反射"
		"fury":
			return "怒気"
		"pursuit":
			return "追撃"
		"offense":
			return "攻勢"
		"defense":
			return "守勢"
		"next_turn_energy_add":
			return "次ターンEnergy"
		"next_turn_draw_add":
			return "次ターンドロー"
		"hand_limit_add":
			return "手札上限"
		"enemy_damage_mul":
			return "敵ダメージ倍率"
	return status_id

func _intent_label_for_ui(intent_id: String) -> String:
	match intent_id:
		"attack":
			return "攻撃"
		"defend":
			return "防御"
		"debuff":
			return "妨害"
		"special":
			return "特殊"
		"heal":
			return "回復"
		"mixed":
			return "複合"
	return intent_id

func _battle_kind_label(kind: String) -> String:
	match kind:
		"common":
			return "通常戦"
		"elite":
			return "エリート"
		"boss":
			return "ボス"
		"final":
			return "Final"
	return kind

func _shuffled_battle_deck() -> Array:
	var cards = []
	for card in state.deck:
		cards.append(_ensure_dict(card).duplicate(true))
	_shuffle_with_rng(cards)
	return cards

func _shuffle_with_rng(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var item = items[i]
		items[i] = items[j]
		items[j] = item

func _load_saved_run() -> bool:
	var payload = save_manager.load_game()
	if payload.is_empty():
		return false
	var profile = _ensure_dict(payload.get("profile", {}))
	var run_payload = _ensure_dict(payload.get("run", {}))
	persistent_memory_flags = _ensure_dict(profile.get("persistent_memory_flags", {})).duplicate(true)
	tutorial_cleared = bool(profile.get("tutorial_cleared", false))
	tutorial_unlocked = bool(profile.get("tutorial_unlocked", false))
	seen_endings = _ensure_array(profile.get("seen_endings", [])).duplicate(true)
	seen_event_ids = _ensure_array(profile.get("seen_event_ids", [])).duplicate(true)
	run_history = _ensure_array(profile.get("run_history", [])).duplicate(true)
	statistics = _ensure_statistics(_ensure_dict(profile.get("statistics", {})))
	loop_index = int(profile.get("loop_index", run_payload.get("loop_index", 1)))
	var saved_rng_state = str(profile.get("rng_state", ""))
	if saved_rng_state.is_valid_int():
		rng.state = int(saved_rng_state)
	state.from_dict(run_payload)
	_normalize_boss_relics_and_energy()
	_normalize_book_progress()
	_normalize_completed_book_relics()
	_migrate_loaded_battle_formation()
	_sync_pending_forced_event_aliases()
	if state.phase == "shop":
		_ensure_shop_card_offers(true if state.shop_card_offers.size() < 6 else false)
		_ensure_shop_relic_offers(true if state.shop_relic_offers.size() < 3 else false)
	if state.phase == "night_map":
		_refresh_unstarted_loaded_night_route()
		_reconnect_loaded_night_route()
		var restored_frontier = _ensure_array(state.night_frontier).duplicate()
		if restored_frontier.is_empty() and state.current_node_index >= 0:
			restored_frontier.append(state.current_node_index)
		_set_night_frontier(restored_frontier)
	return true

func _refresh_unstarted_loaded_night_route() -> bool:
	if state.phase != "night_map":
		return false
	var max_depth = -1
	for node_variant in state.night_nodes:
		var node = _ensure_dict(node_variant)
		if bool(node.get("visited", false)) or bool(node.get("cleared", false)):
			return false
		max_depth = maxi(max_depth, int(node.get("depth", max_depth + 1)))
	if max_depth + 1 == night_template_tokens(state.day).size():
		return false
	state.night_nodes = _build_night_nodes()
	state.night_frontier = _initial_night_frontier()
	state.current_node_index = state.night_frontier[0] if not state.night_frontier.is_empty() else -1
	return true

func _reconnect_loaded_night_route() -> void:
	if state.night_nodes.is_empty():
		return
	var columns_by_depth = {}
	var max_depth = -1
	for index in range(state.night_nodes.size()):
		var node = _ensure_dict(state.night_nodes[index]).duplicate(true)
		var depth = int(node.get("depth", index))
		max_depth = maxi(max_depth, depth)
		node["next"] = []
		node["prev"] = []
		state.night_nodes[index] = node
		if not columns_by_depth.has(depth):
			columns_by_depth[depth] = []
		columns_by_depth[depth].append(index)
	var columns = []
	for depth in range(max_depth + 1):
		var column = _ensure_array(columns_by_depth.get(depth, []))
		column.sort_custom(func(a, b): return int(_ensure_dict(state.night_nodes[int(a)]).get("lane", int(a))) < int(_ensure_dict(state.night_nodes[int(b)]).get("lane", int(b))))
		columns.append(column)
	_connect_night_columns(state.night_nodes, columns)

func _migrate_loaded_battle_formation() -> void:
	if state.phase != "battle":
		return
	var loaded_enemies = _ensure_array(state.battle.get("enemies", []))
	if loaded_enemies.is_empty():
		return
	var enemies = []
	for enemy_state_variant in loaded_enemies:
		if enemies.size() >= 5:
			break
		var enemy_state = _ensure_dict(enemy_state_variant).duplicate(true)
		enemy_state["row"] = "back" if str(enemy_state.get("row", "front")) == "back" else "front"
		enemies.append(enemy_state)
	if loaded_enemies.size() > 5:
		for enemy_state_variant in loaded_enemies:
			var enemy_state = _ensure_dict(enemy_state_variant)
			if bool(enemy_state.get("is_encounter_leader", false)) and not enemies.has(enemy_state):
				enemies[enemies.size() - 1] = enemy_state.duplicate(true)
				break
	_layout_enemy_states(enemies)
	state.battle["enemies"] = enemies
	var selected = clampi(int(state.battle.get("selected_enemy_index", 0)), 0, enemies.size() - 1)
	state.battle["selected_enemy_index"] = selected
	_sync_enemy_mirror_from_current()

func _sync_pending_forced_event_aliases() -> void:
	if state.pending_forced_events.is_empty() and state.pending_forced_event_id != "":
		state.pending_forced_events.append(state.pending_forced_event_id)
	state.pending_forced_event_id = str(state.pending_forced_events[0]) if not state.pending_forced_events.is_empty() else ""

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
