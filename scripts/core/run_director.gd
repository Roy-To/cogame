extends RefCounted
class_name RunDirector

signal save_completed(success: bool)

const BattleEngineClass = preload("res://scripts/core/battle_engine.gd")
const CardText = preload("res://scripts/core/card_text.gd")

const DataStoreClass = preload("res://scripts/core/data_store.gd")
const SaveManagerClass = preload("res://scripts/core/save_manager.gd")
const RunStateClass = preload("res://scripts/core/run_state.gd")
const NightRoutePlannerClass = preload("res://scripts/core/night_route_planner.gd")
const ShopServiceClass = preload("res://scripts/core/shop_service.gd")
const RewardServiceClass = preload("res://scripts/core/reward_service.gd")
const RunHistoryServiceClass = preload("res://scripts/core/run_history_service.gd")
const RunTextClass = preload("res://scripts/core/run_text.gd")
const EncounterBuilderClass = preload("res://scripts/core/encounter_builder.gd")
const BattleEffectsClass = preload("res://scripts/core/battle_effects.gd")
const BattleTraitsClass = preload("res://scripts/core/battle_traits.gd")
const BattleSpecialsClass = preload("res://scripts/core/battle_specials.gd")
const EndingServiceClass = preload("res://scripts/core/ending_service.gd")
const BackflowServiceClass = preload("res://scripts/core/backflow_service.gd")
const RETURN_AFTER_ELITE_RELIC_CARD = "__elite_card_reward__"
const RETURN_AFTER_BOSS_RELIC = "__boss_relic_reward__"
const RUN_MODE_NORMAL = "normal"
const RUN_MODE_HARD = "hard"

var state
var data
var save_manager
var rng = RandomNumberGenerator.new()
var battle_engine = BattleEngineClass.new()
var night_route_planner = NightRoutePlannerClass.new()
var shop_service = ShopServiceClass.new()
var reward_service = RewardServiceClass.new()
var run_history_service = RunHistoryServiceClass.new()
var run_text = RunTextClass.new(self)
var encounter_builder = EncounterBuilderClass.new(self)
var battle_effects = BattleEffectsClass.new(self)
var battle_traits = BattleTraitsClass.new(self)
var battle_specials = BattleSpecialsClass.new(self)
var ending_service = EndingServiceClass.new(self)
var backflow_service = BackflowServiceClass.new(self)
var persistent_memory_flags = {}
var tutorial_cleared = false
var tutorial_unlocked = false
var seen_endings = []
var seen_event_ids = []
var run_history = []
var statistics = {}
var loop_index = 1

func _init(catalog = null, with_storage: bool = true) -> void:
	data = catalog if catalog != null else DataStoreClass.new()
	if with_storage:
		save_manager = SaveManagerClass.new()
	rng.randomize()
	shop_service.bind(self)
	reward_service.bind(self)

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

func begin_new_run(play_tutorial: bool = true, force_tutorial: bool = false, new_run_mode: String = RUN_MODE_NORMAL) -> void:
	if state == null:
		return
	if state.phase == "ended":
		loop_index = maxi(loop_index, state.loop_index) + 1
	else:
		loop_index = maxi(loop_index, state.loop_index)
		if not play_tutorial and loop_index <= 1:
			loop_index = 2
	var tutorial_mode = force_tutorial or (play_tutorial and loop_index == 1)
	state.reset(data.run_config, data.starting_deck(), loop_index, persistent_memory_flags, tutorial_mode, _sanitize_run_mode(new_run_mode))
	_open_fixed_day_event_if_any()
	save_run()

func begin_new_game(new_run_mode: String = RUN_MODE_NORMAL) -> void:
	# New Game resets the current run, but profile progress decides whether the
	# tutorial is still the next run to play.
	begin_new_run(not (tutorial_cleared or tutorial_unlocked), false, new_run_mode)

func unlock_tutorial() -> void:
	tutorial_unlocked = true
	begin_new_run(false, false, state.run_mode if state != null else RUN_MODE_NORMAL)

func begin_tutorial_replay(new_run_mode: String = "") -> void:
	var resolved_mode = new_run_mode
	if resolved_mode == "" and state != null:
		resolved_mode = state.run_mode
	begin_new_run(true, true, _sanitize_run_mode(resolved_mode))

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
	var saved = save_manager.save_game(payload)
	save_completed.emit(saved)
	return saved

func _build_save_meta(run_payload: Dictionary) -> Dictionary:
	return {
		"day": int(run_payload.get("day", 1)),
		"phase": str(run_payload.get("phase", "day")),
		"loop_index": int(run_payload.get("loop_index", loop_index)),
		"run_mode": str(run_payload.get("run_mode", RUN_MODE_NORMAL)),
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
	var day_action_mp_bonus = battle_traits.relic_bonus_total("day_action_mp_add")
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
		if battle_traits.relic_bonus_total("question_ambush_avoid") > 0:
			state.log_event("小さな羅針盤が危険を示した。不意打ちを回避した。")
			_advance_after_node()
			return true
		state.log_event("物陰から敵が現れた。不意打ち戦闘に入る。")
		encounter_builder.start_encounter_for_kind(str(effect.get("kind", "common")), str(effect.get("encounter_template_id", "")))
		return true
	return false

func resolve_shop(option: String) -> void:
	shop_service.resolve(option)

func shop_card_cost(card: Dictionary) -> int:
	return shop_service.card_cost(card)

func shop_relic_cost(relic: Dictionary) -> int:
	return shop_service.relic_cost(relic)

func shop_remove_limit() -> int:
	return shop_service.remove_limit()

func shop_remove_cost() -> int:
	return shop_service.remove_cost()

func shop_remove_remaining() -> int:
	return shop_service.remove_remaining()

func can_use_shop_remove() -> bool:
	return shop_service.can_remove()

func _enter_shop(force_roll: bool = false) -> void:
	shop_service.enter(force_roll)

func _ensure_shop_card_offers(force_roll: bool = false) -> void:
	shop_service.ensure_card_offers(force_roll)

func _ensure_shop_relic_offers(force_roll: bool = false) -> void:
	shop_service.ensure_relic_offers(force_roll)

func enter_night_node(index: int) -> void:
	if state.phase != "night_map":
		return
	if not _available_night_node_indices().has(index):
		state.log_event("今はそのノードへ進めない。")
		return
	_claim_night_node(index)
	var forced_id = backflow_service.consume_pending_forced_event()
	if forced_id != "":
		var forced_event = data.get_event(forced_id)
		if not forced_event.is_empty():
			state.log_event("逆流に引かれて予定外の夜イベントが発生した。")
			_open_event(forced_event, "night_map", true)
			return
	var node = _ensure_dict(state.night_nodes[index])
	match str(node.get("kind", "combat")):
		"combat":
			encounter_builder.start_encounter_for_kind("common", str(node.get("encounter_template_id", "")))
			if state.phase == "battle":
				state.battle["tutorial_step"] = int(node.get("tutorial_step", 0))
		"event":
			_open_random_night_event()
		"rest":
			state.phase = "rest"
			state.log_event("小休止に辿り着いた。息を整える。")
		"elite", "elite_option":
			encounter_builder.start_encounter_for_kind("elite")
		"treasure":
			_open_relic_reward("night_map", true, 3, "treasure_day%d" % state.day, ["common", "uncommon", "rare"])
		"boss":
			encounter_builder.start_encounter_for_kind("boss")
		"final":
			ending_service.enter_finale()

func rest_heal_amount() -> int:
	var ratio = 0.3 + battle_traits.relic_bonus_float_total("rest_heal_ratio_add")
	var recovery = maxi(6, ceili(float(state.max_hp) * ratio))
	return mini(recovery, maxi(0, state.max_hp - state.hp))

func resolve_rest(option: String) -> void:
	if state.phase != "rest":
		return
	match option:
		"heal":
			var heal_amount = rest_heal_amount()
			state.hp += heal_amount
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
	ending_service.enter_finale()

func battle_card_unavailable_reason(card: Dictionary, check_target: bool = true) -> String:
	var mode = BattleEngineClass.CardCheck.PREVIEW if check_target else BattleEngineClass.CardCheck.PREVIEW_WITHOUT_TARGET
	return battle_engine.card_unavailable_reason(self, card, mode)

func play_battle_card(index: int) -> void:
	battle_engine.play_card(self, index)

func end_battle_turn() -> void:
	battle_engine.end_turn(self)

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
	battle_specials.apply_after_combat_effects(battle)
	state.battle = {}
	battle_traits.apply_relic_battle_end_effects(false)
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
	battle_effects.apply_damage_to_side("enemy", maxi(1, lethal_damage))
	battle_effects.handle_enemy_defeated(enemy_index)

func debug_start_encounter_template(template_id: String) -> void:
	var template = data.get_encounter_template(template_id)
	if template.is_empty():
		state.log_event("DEBUG: encounter_template が見つからない: %s" % template_id)
		return
	var kind = str(template.get("kind", "common"))
	var enemies = encounter_builder.build_battle_enemies_from_template(kind, template_id)
	if enemies.is_empty():
		state.log_event("DEBUG: encounter_template から敵を生成できない: %s" % template_id)
		return
	state.pending_return_phase = "night_map"
	state.pending_advance_node = false
	encounter_builder.start_battle_with_enemies(kind, enemies, template_id)
	state.log_event("DEBUG: encounter_template %s を開始。" % template_id)

func choose_card_reward(index: int) -> void:
	reward_service.choose_card(index)

func choose_relic_reward(index: int) -> void:
	reward_service.choose_relic(index)

func skip_card_reward() -> void:
	reward_service.skip_card()

func choose_card_delete(index: int) -> void:
	reward_service.choose_delete(index)

func choose_card_upgrade(index: int) -> void:
	reward_service.choose_upgrade(index)

func cancel_card_delete() -> void:
	reward_service.cancel_delete()

func cancel_card_upgrade() -> void:
	reward_service.cancel_upgrade()

func resolve_memory_choice(choice_id: String) -> void:
	reward_service.resolve_memory(choice_id)

func memory_choice_spec(choice_id: String) -> Dictionary:
	return reward_service.memory_spec(choice_id)

func current_memory_choice_data() -> Dictionary:
	return reward_service.current_memory_data()

func _add_memory_choice_flag(choice_id: String) -> void:
	reward_service._add_memory_flag(choice_id)

func _memory_choice_flag_id(day: int, choice_id: String) -> String:
	return reward_service._memory_flag_id(day, choice_id)

func status_text() -> String:
	return run_text.status_text()

func deck_text() -> String:
	return run_text.deck_text()

func battle_summary_text() -> String:
	return run_text.battle_summary_text()

func log_text() -> String:
	return run_text.log_text()

func narrative_text() -> String:
	return run_text.narrative_text()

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
			backflow_service.change_distortion(-1, "『睡眠と夢』を読み終えた。")
			_add_card_to_deck("mem_morning_breath", 1)
			_add_flag("run_book_sleep_complete")
		"book_key":
			state.mp += 15
			_add_card_to_deck("mem_returning_key", 1)
			_add_flag("run_book_key_complete")
			_add_flag("run_truth_key_read")
		"book_mirror":
			state.mp += 12
			backflow_service.change_distortion(1, "『鏡の章』を読み終えた。")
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
	_recover_hp_for_new_day()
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
	var tokens = night_template_tokens(state.day)
	return night_route_planner.build_nodes(tokens, state.day, _is_tutorial_loop() and state.day == 1)

func night_template_tokens(day: int = -1) -> Array:
	var resolved_day = state.day if day <= 0 and state != null else day
	var tokens = _ensure_array(data.night_template_for_day(resolved_day)).duplicate()
	if state != null and not _is_tutorial_loop() and state.loop_index == 2 and state.run_mode == RUN_MODE_HARD:
		tokens = night_route_planner.extended_tokens(tokens)
	elif state != null and not _is_tutorial_loop() and state.loop_index >= 3:
		tokens = night_route_planner.repeat_run_tokens(tokens)
	if [1, 3, 5].has(resolved_day):
		tokens.append("CHEST")
	return tokens

func _night_column_blueprints(token: String, depth: int, total: int) -> Array:
	return night_route_planner.column_blueprints(token, depth, total)

func _open_question_positive_bonus(event: Dictionary) -> bool:
	if bool(event.get("relic_positive_bonus", false)):
		return false
	if state.pending_return_phase != "night_map" or not state.pending_advance_node:
		return false
	if battle_traits.relic_bonus_total("question_bonus_positive_choices") <= 0 or not _current_night_node_is_question():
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
	return night_route_planner.extended_tokens(tokens)

func _repeat_run_night_tokens(tokens: Array) -> Array:
	return night_route_planner.repeat_run_tokens(tokens)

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
	night_route_planner.connect_columns(nodes, columns, state.day if state != null else 1)

func _lane_targets(lane: int, from_count: int, to_count: int, depth: int = 0) -> Array:
	return night_route_planner.lane_targets(lane, from_count, to_count, state.day if state != null else 1, depth)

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
	encounter_builder.start_battle(kind, enemy)

func _start_battle_with_enemies(kind: String, enemies: Array, template_id: String = "") -> void:
	encounter_builder.start_battle_with_enemies(kind, enemies, template_id)

func _build_battle_enemies(kind: String, primary_enemy: Dictionary) -> Array:
	return encounter_builder.build_battle_enemies(kind, primary_enemy)

func _encounter_template_is_available(template: Dictionary) -> bool:
	return encounter_builder.encounter_template_is_available(template)

func _make_enemy_state(enemy: Dictionary, max_hp: int, slot_index: int, row: String, column: String) -> Dictionary:
	return encounter_builder.make_enemy_state(enemy, max_hp, slot_index, row, column)

func _enemy_row_for_slot(index: int, count: int) -> String:
	return encounter_builder.enemy_row_for_slot(index, count)

func _enemy_row_for_slot_index(slot_index: int) -> String:
	return encounter_builder.enemy_row_for_slot_index(slot_index)

func _enemy_row_label(row: String) -> String:
	return encounter_builder.enemy_row_label(row)

func _apply_battle_start_effects() -> void:
	for card_variant in state.deck:
		var card = _ensure_dict(card_variant)
		for effect in _ensure_array(card.get("battle_start_effects", [])):
			battle_effects.apply_battle_effect(_ensure_dict(effect), "player", "enemy", card)
	battle_traits.apply_relic_battle_start_effects()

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
	battle_specials.expire_start_of_player_turn_buffs()
	if is_first_turn:
		var start_block = battle_traits.relic_bonus_total("battle_start_block_add")
		if state.first_battle_block_bonus > 0:
			start_block += state.first_battle_block_bonus
			state.first_battle_block_bonus = 0
		if start_block > 0:
			battle["player_block"] = start_block
			state.log_event("戦闘開始時の備えで Block +%d。" % start_block)
	battle_specials.handle_player_turn_start_specials()
	var energy_penalty = battle_effects.status_value("player", "sedate")
	if energy_penalty > 0:
		battle_effects.remove_status("player", "sedate")
	var energy_bonus = battle_effects.consume_player_buff_amount("next_turn_energy_add")
	var carried_energy = int(battle.get("carried_energy", 0))
	battle["carried_energy"] = 0
	var max_energy = maxi(0, state.energy + battle_traits.power_total("base_energy_add"))
	battle["max_energy"] = max_energy
	battle["energy"] = maxi(0, max_energy + energy_bonus + carried_energy - energy_penalty)
	var draw_bonus = battle_effects.consume_player_buff_amount("next_turn_draw_add") + battle_traits.relic_bonus_total("turn_start_draw_add")
	if is_first_turn:
		draw_bonus += battle_traits.relic_bonus_total("battle_start_draw_add")
	battle_traits.apply_relic_turn_start_effects()
	if state.phase != "battle":
		return
	var pre_draw_hand_size = _ensure_array(battle.get("hand", [])).size()
	var draw_count = maxi(0, 5 + draw_bonus)
	_draw_cards(draw_count)
	battle_traits.handle_power_turn_start(pre_draw_hand_size)
	battle_traits.apply_relic_hand_cost_adjustments()
	battle_specials.apply_card_locking_turn_start()
	_update_enemy_intent()

func _execute_enemy_turn() -> void:
	battle_engine.execute_enemy_turn(self)

func _apply_battle_effects(effects: Array, actor_side: String, default_target_side: String, card: Dictionary = {}) -> void:
	battle_effects.apply_battle_effects(effects, actor_side, default_target_side, card)

func _apply_battle_effect(effect: Dictionary, actor_side: String, default_target_side: String, card: Dictionary = {}) -> void:
	battle_effects.apply_battle_effect(effect, actor_side, default_target_side, card)

func _deal_damage(attacker_side: String, target_side: String, amount: int, times: int) -> void:
	battle_effects.deal_damage(attacker_side, target_side, amount, times)

func _heal_side(side: String, amount: int) -> void:
	battle_effects.heal_side(side, amount)

func _handle_enemy_defeated(defeated_index: int = -1) -> void:
	battle_effects.handle_enemy_defeated(defeated_index)

func _add_status(side: String, status_id: String, amount: int) -> void:
	battle_effects.add_status(side, status_id, amount)

func _status_value(side: String, status_id: String) -> int:
	return battle_effects.status_value(side, status_id)

func _tick_statuses(side: String) -> void:
	battle_effects.tick_statuses(side)

func _tick_decaying_buffs(side: String) -> void:
	battle_effects.tick_decaying_buffs(side)

func _add_buff(side: String, buff_id: String, turns: int, meta: Dictionary = {}) -> void:
	battle_effects.add_buff(side, buff_id, turns, meta)

func _buff_amount(side: String, buff_id: String) -> int:
	return battle_effects.buff_amount(side, buff_id)

func _current_player_hand_limit() -> int:
	var buffs = battle_effects.buff_map("player")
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
		battle_effects.apply_battle_effect(_ensure_dict(effect), "player", "enemy", card)
		if state.phase != "battle":
			return

func _apply_hand_end_turn_effects() -> void:
	var hand = _ensure_array(_battle().get("hand", []))
	for card_variant in hand:
		var card = _ensure_dict(card_variant)
		for effect in _ensure_array(card.get("end_turn_effects", [])):
			battle_effects.apply_battle_effect(_ensure_dict(effect), "player", "enemy", card)
			if state.phase != "battle":
				return

func _discard_hand_all() -> void:
	var battle = _battle()
	var hand = _ensure_array(battle.get("hand", []))
	var discard = _ensure_array(battle.get("discard_pile", []))
	for card in hand:
		discard.append(battle_specials.sanitize_battle_card(card))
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
		discard.append(battle_specials.sanitize_battle_card(hand[pick]))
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
	cards.append(battle_specials.sanitize_battle_card(card))
	_battle()[zone] = cards

func _handle_player_turn_start_specials() -> void:
	battle_specials.handle_player_turn_start_specials()

func _handle_player_end_turn_specials() -> void:
	battle_specials.handle_player_end_turn_specials()

func _handle_enemy_turn_end_specials() -> void:
	battle_specials.handle_enemy_turn_end_specials()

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
	var bonus = battle_effects.status_value("enemy", "fury")
	var pursuit_stacks = battle_effects.status_value("enemy", "pursuit")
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
	multiplier *= _run_mode_balance_float("enemy_damage_multiplier", 1.0, 0.0, INF)
	return multiplier

func _enemy_hp_multiplier() -> float:
	var multiplier = _run_mode_balance_float("enemy_hp_multiplier", 1.0, -INF, INF)
	return multiplier if multiplier > 0.0 else 1.0

func _recover_hp_for_new_day() -> void:
	if state == null:
		return
	if state.max_hp <= 0:
		state.hp = 0
		return
	var missing_hp = maxi(0, state.max_hp - state.hp)
	var retain_ratio = _run_mode_balance_float("next_day_missing_hp_retain", 0.0, 0.0, 1.0)
	var retained_missing_hp = int(ceil(float(missing_hp) * retain_ratio))
	state.hp = clampi(state.max_hp - retained_missing_hp, 1, state.max_hp)

func _run_mode_balance_float(key: String, fallback: float, minimum: float, maximum: float) -> float:
	if state == null or _is_tutorial_loop():
		return fallback
	var modes = _ensure_dict(data.run_config.get("run_modes", {}))
	var normal_config = _ensure_dict(modes.get(RUN_MODE_NORMAL, {}))
	var mode_config = _ensure_dict(modes.get(state.run_mode, normal_config))
	var value = mode_config.get(key, normal_config.get(key, fallback))
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return fallback
	return clampf(float(value), minimum, maximum)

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
	var intent = run_text.intent_label_for_ui(str(action_data.get("intent", "special")))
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
				parts.append("%s %d" % [run_text.status_label_for_ui(str(effect.get("status", "status"))), int(effect.get("stacks", 1))])
			"card_add":
				parts.append("カード追加 %s" % str(effect.get("card_id", "card")))
	for part in battle_specials.special_intent_parts(action_id):
		parts.append(part)
	return "%s: %s" % [intent, ", ".join(parts)]

func _on_battle_victory() -> void:
	if state.phase != "battle":
		return
	var battle = _battle().duplicate(true)
	var kind = str(battle.get("kind", "common"))
	var enemy = _ensure_dict(battle.get("encounter_leader", battle.get("enemy", {})))
	var enemy_name = _enemy_group_name()
	battle_specials.apply_after_combat_effects(battle)
	state.battle = {}
	state.phase = "night_map"
	state.log_event("%s に勝利した。" % enemy_name)
	backflow_service.apply_enemy_distortion_risk(enemy)
	battle_traits.apply_relic_battle_end_effects(true)
	match kind:
		"common":
			var common_mp_reward = 3
			var relic_mp_bonus = battle_traits.relic_bonus_total("common_win_mp_add")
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
			ending_service.finish_run(true)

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
	return encounter_builder.configure_normal_final_boss(enemy)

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
		ending_service.finish_run(true)
		return
	if state.day == RunStateClass.MAX_DAY - 1:
		if not ending_service.resolve_day6_ending_or_unlock_day7():
			return
	state.day += 1
	state.log_event("朝になった。Day %d へ進む。" % state.day)
	state.night_frontier = []
	_start_new_day()

func _resolve_day6_ending_or_unlock_day7() -> bool:
	return ending_service.resolve_day6_ending_or_unlock_day7()

func _handle_defeat(source: String) -> void:
	var battle_snapshot = {}
	if state.phase == "battle":
		battle_snapshot = _battle().duplicate(true)
		battle_specials.apply_after_combat_effects(battle_snapshot)
		battle_traits.apply_relic_battle_end_effects(false)
	if str(battle_snapshot.get("kind", "")) == "final":
		state.battle = {}
		ending_service.finish_run(false)
		return
	state.battle = {}
	state.hp = state.max_hp
	var mp_loss = _defeat_mp_loss_for_day(state.day)
	state.mp -= mp_loss
	state.retire_count += 1
	state.night_frontier = []
	backflow_service.clear_pending_enemy_warps()
	backflow_service.clear_pending_forced_events()
	state.pending_memory_boss = {}
	state.log_event("%s に敗北。夢から覚めて MP -%d。Retire +1。" % [source, mp_loss])
	if _is_tutorial_loop():
		if state.day >= RunStateClass.MAX_DAY:
			ending_service.finish_instant_ending(str(data.ending_rules.get("loop1_fixed", "ed_hospital")), "白い天井が近づいた。")
			return
		state.mp = maxi(0, state.mp)
		_finish_night()
		return
	if state.retire_count >= 3 and state.distortion < int(_ensure_dict(data.ending_rules.get("distortion", {})).get("fiction_min", 10)):
		ending_service.finish_instant_ending("ed_bad1", "沈む前に、夜がそこで途切れた。")
		return
	if state.mp < 0:
		ending_service.finish_instant_ending("ed_midrun_break", "記憶が尽き、夜をこれ以上つなぎ止められなかった。")
		return
	state.mp = maxi(0, state.mp)
	if state.day >= RunStateClass.MAX_DAY:
		ending_service.finish_instant_ending("ed_bad2", "Day7の底へ届く前に、夜が閉じた。")
		return
	_finish_night()

func _finish_instant_ending(ending_id: String, message: String) -> void:
	ending_service.finish_instant_ending(ending_id, message)

func _record_run_history(ending_id: String) -> void:
	ending_service.record_run_history(ending_id)

func run_history_average(group: String) -> Dictionary:
	return run_history_service.average(run_history, group)

func run_history_mode_summary(run_mode: String) -> Dictionary:
	return run_history_service.mode_summary(run_history, run_mode)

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

func _resolve_final_route_plan() -> Dictionary:
	return ending_service.resolve_final_route_plan()

func _rule_matches(rule: Dictionary) -> bool:
	return ending_service.rule_matches(rule)

func _is_true_ready() -> bool:
	return ending_service.is_true_ready()

func _final_prelude_text(route_id: String) -> String:
	return ending_service.final_prelude_text(route_id)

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

func _apply_effects(effects: Array, reserve_backflow: bool = false) -> void:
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
					mp_amount += battle_traits.relic_bonus_total("day_mp_gain_flat")
					mp_amount = int(round(float(mp_amount) * (1.0 + battle_traits.relic_bonus_float_total("day_mp_gain_mul"))))
				state.mp += mp_amount
				state.log_event("MP %s%d。" % ["+" if mp_amount >= 0 else "", mp_amount])
			"distortion_add":
				backflow_service.change_distortion(int(effect.get("amount", 0)), str(effect.get("reason", "")))
			"distortion_sub":
				backflow_service.change_distortion(-int(effect.get("amount", 0)), str(effect.get("reason", "")))
			"pressure_add":
				backflow_service.apply_backflow_pressure(int(effect.get("amount", 0)), reserve_backflow)
			"st_add":
				backflow_service.change_st(int(effect.get("amount", 0)), reserve_backflow)
			"st_sub":
				backflow_service.change_st(-int(effect.get("amount", 0)), reserve_backflow)
			"flag_add":
				_add_flag(str(effect.get("flag_id", "")))
			"buff_add":
				_apply_buff(effect)
			"queue_backflow_roll":
				backflow_service.request_backflow_roll(reserve_backflow)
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
				backflow_service.queue_pending_enemy_warp(meta)
			state.log_event("この先の戦闘が歪む気配が増えた。")
		_:
			state.log_event("バフ %s を受けた。" % buff_id)

func _apply_night_prep_buffs() -> void:
	var heal_amount = state.night_start_heal_bonus + battle_traits.relic_bonus_total("night_start_heal_add")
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

func preview_reward_choice_count(base: int = 3) -> int:
	return base + state.reward_choice_bonus + battle_traits.relic_bonus_total("card_reward_choice_add")

func _reward_choice_count(base: int) -> int:
	var count = preview_reward_choice_count(base)
	state.reward_choice_bonus = 0
	return count

func _apply_relic_battle_end_effects(include_win_effects: bool = false) -> void:
	battle_traits.apply_relic_battle_end_effects(include_win_effects)

func _clear_leftover_energy() -> void:
	battle_traits.clear_leftover_energy()

func _has_active_power(card_id: String) -> bool:
	return battle_traits.has_active_power(card_id)

func _activate_power(card: Dictionary) -> void:
	battle_traits.activate_power(card)

func _handle_power_turn_start(pre_draw_hand_size: int = -1) -> void:
	battle_traits.handle_power_turn_start(pre_draw_hand_size)

func _handle_power_card_played(card: Dictionary) -> void:
	battle_traits.handle_power_card_played(card)

func active_power_summary() -> String:
	return battle_traits.active_power_summary()

func _apply_relic_power_play_effects() -> void:
	battle_traits.apply_relic_power_play_effects()

func _handle_enemy_power_reactions() -> void:
	battle_traits.handle_enemy_power_reactions()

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
	return battle_traits.relic_bonus_total(key)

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
		if after_effect.get("op") == "hp_damage" and before_effect.get("target") != after_effect.get("target"):
			changes.append("対象 %s→%s" % [CardText.target_label(before_effect.get("target", "target")), CardText.target_label(after_effect.get("target", "target"))])
		for value_key in ["amount", "stacks", "turns", "count", "times"]:
			if not before_effect.has(value_key) and not after_effect.has(value_key):
				continue
			var before_value = int(before_effect.get(value_key, 0))
			var after_value = int(after_effect.get(value_key, before_value))
			if before_value == after_value:
				continue
			if value_key == "stacks" and after_effect.get("op") == "status_remove":
				changes.append("%s %s→%s" % [label, "全て" if before_value < 0 else str(before_value), "全て" if after_value < 0 else str(after_value)])
				continue
			var suffix = "回数" if value_key == "times" else ""
			changes.append("%s%s %d→%d" % [label, suffix, before_value, after_value])
		var before_meta = _ensure_dict(before_effect.get("meta", {}))
		var after_meta = _ensure_dict(after_effect.get("meta", {}))
		for meta_key_variant in after_meta.keys():
			var meta_key = str(meta_key_variant)
			if meta_key == "mul" and after_effect.get("buff_id") == "damage_taken_mul":
				var previous = CardText.damage_modifier(before_meta)
				var current = CardText.damage_modifier(after_meta)
				if previous != current:
					changes.append("被ダメージ %s→%s" % [previous, current])
				continue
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
	if op == "status_add" or op == "status_remove":
		var status = str(effect.get("status", "状態"))
		var label = "デバフ" if status == "debuff" else run_text.status_label_for_ui(status)
		return label + "解除" if op == "status_remove" else label
	if op == "buff_add":
		return run_text.status_label_for_ui(str(effect.get("buff_id", "バフ")))
	return {
		"hp_damage": "ダメージ",
		"block_add": "ブロック",
		"draw": "ドロー",
		"energy_add": "EN",
		"hp_heal": "HP回復",
		"card_upgrade": "強化枚数",
		"hand_discard_random": "手札破棄枚数"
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

func _change_st(amount: int) -> void:
	backflow_service.change_st(amount)

func _flush_battle_backflows() -> void:
	backflow_service.flush_battle_backflows()

func _change_distortion(amount: int, reason: String = "") -> void:
	backflow_service.change_distortion(amount, reason)

func enqueue_backflow_roll() -> void:
	backflow_service.enqueue_backflow_roll()

func _handle_player_card_specials(card: Dictionary) -> void:
	battle_specials.handle_player_card_specials(card)

func _apply_enemy_action_specials(action_id: String) -> void:
	battle_specials.apply_enemy_action_specials(action_id)

func _apply_enemy_damage_reduction(amount: int) -> int:
	return battle_specials.apply_enemy_damage_reduction(amount)

func _apply_player_damage_modifiers(amount: int) -> int:
	return battle_specials.apply_player_damage_modifiers(amount)

func _queue_card_after_combat_effects(card: Dictionary) -> void:
	battle_specials.queue_card_after_combat_effects(card)

func _update_corridor_loop_after_turn() -> void:
	battle_specials.update_corridor_loop_after_turn()

func _apply_card_locking_turn_start() -> void:
	battle_specials.apply_card_locking_turn_start()

func _try_unlock_locked_cards_from_block() -> void:
	battle_specials.try_unlock_locked_cards_from_block()

func _unlock_locked_cards(count: int) -> int:
	return battle_specials.unlock_locked_cards(count)

func _reflect_release_damage(special: Dictionary) -> int:
	return battle_specials.reflect_release_damage(special)

func _consume_pending_enemy_warp() -> Dictionary:
	return backflow_service.consume_pending_enemy_warp()

func _queue_pending_forced_event(event_id: String) -> void:
	backflow_service.queue_pending_forced_event(event_id)

func _consume_pending_forced_event() -> String:
	return backflow_service.consume_pending_forced_event()

func _backflow_forced_events_for_day(day_key: String) -> Array:
	return backflow_service.backflow_forced_events_for_day(day_key)

func _trigger_backflow_forced_event(event_id: String, prefix: String = "逆流") -> void:
	backflow_service.trigger_backflow_forced_event(event_id, prefix)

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

func _card_target_blocked_reason(card: Dictionary, repair_selection: bool = true) -> String:
	if not _card_uses_selected_enemy_target(card):
		return ""
	return enemy_target_blocked_reason(_current_enemy_index(repair_selection), card)

func _card_uses_selected_enemy_target(card: Dictionary) -> bool:
	for effect_variant in _ensure_array(card.get("effects", [])):
		var effect = _ensure_dict(effect_variant)
		if str(effect.get("target", "target")) == "target" and battle_effects.resolve_target_side(effect, "player", "enemy") == "enemy":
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

func _current_enemy_index(repair_selection: bool = true) -> int:
	var living = _living_enemy_indices()
	if living.is_empty():
		return -1
	var selected = int(_battle().get("selected_enemy_index", living[0]))
	if living.has(selected):
		return selected
	if repair_selection:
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
		encounter_builder.enemy_row_label(str(enemy_state.get("row", ""))),
		str(enemy.get("name", "敵"))
	]

func _status_map(side: String) -> Dictionary:
	return battle_effects.status_map(side)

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

func _buff_map(side: String) -> Dictionary:
	return battle_effects.buff_map(side)

func _set_buff_map(side: String, value: Dictionary) -> void:
	battle_effects.set_buff_map(side, value)

func _status_summary(side: String) -> String:
	return run_text.status_summary(side)

func _status_summary_for_ui(side: String) -> String:
	return run_text.status_summary_for_ui(side)

func _status_label_for_ui(status_id: String) -> String:
	return run_text.status_label_for_ui(status_id)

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
	backflow_service.sync_pending_forced_event_aliases()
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
	encounter_builder.layout_enemy_states(enemies)
	state.battle["enemies"] = enemies
	var selected = clampi(int(state.battle.get("selected_enemy_index", 0)), 0, enemies.size() - 1)
	state.battle["selected_enemy_index"] = selected
	_sync_enemy_mirror_from_current()

func _sanitize_run_mode(value) -> String:
	var candidate = str(value).to_lower()
	if candidate == RUN_MODE_NORMAL or candidate == RUN_MODE_HARD:
		return candidate
	return RUN_MODE_NORMAL

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
