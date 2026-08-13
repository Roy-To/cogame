extends RefCounted

var _host_ref: WeakRef
var host:
	get:
		return _host_ref.get_ref() if _host_ref != null else null

func bind(run_director) -> void:
	_host_ref = weakref(run_director)

func choose_card(index: int) -> void:
	if host.state.phase != "card_reward":
		return
	if index < 0 or index >= host.state.pending_card_choices.size():
		host.state.log_event("そのカードは選べない。")
		return
	var card = host._ensure_dict(host.state.pending_card_choices[index])
	host.state.deck.append(card.duplicate(true))
	host.state.log_event("カード『%s』をデッキに加えた。" % str(card.get("name", "Unknown")))
	host._close_card_subphase()

func choose_relic(index: int) -> void:
	if host.state.phase != "relic_reward":
		return
	if index < 0 or index >= host.state.pending_relic_choices.size():
		host.state.log_event("そのレリックは選べない。")
		return
	var relic = host._ensure_dict(host.state.pending_relic_choices[index])
	host._grant_relic(str(relic.get("id", "")))
	var return_phase = host.state.pending_return_phase
	var advance_node = host.state.pending_advance_node
	host.state.pending_relic_choices = []
	host.state.pending_card_choices = []
	host.state.pending_delete_choices = []
	host._clear_pending_phase()
	if return_phase == "__elite_card_reward__":
		host._open_card_reward("night_map", advance_node, host._reward_choice_count(3), "commonPlus")
		return
	if return_phase == "__boss_memory__":
		host.state.phase = "memory_choice"
		return
	host.state.phase = return_phase if return_phase != "" else "day"
	if advance_node:
		host._advance_after_node()
	elif host.state.phase == "day":
		host._after_day_resolution()

func skip_card() -> void:
	if host.state.phase != "card_reward":
		return
	host.state.log_event("カード報酬を見送った。")
	host._close_card_subphase()

func choose_delete(index: int) -> void:
	if host.state.phase != "card_delete":
		return
	if index < 0 or index >= host.state.pending_delete_choices.size():
		host.state.log_event("そのカードは削除できない。")
		return
	var deck_index = int(host.state.pending_delete_choices[index])
	if deck_index < 0 or deck_index >= host.state.deck.size():
		host.state.log_event("削除対象が不正になった。")
		host._close_generic_subphase()
		return
	var removed = host._ensure_dict(host.state.deck[deck_index])
	if host.state.pending_return_phase == "shop" and host.state.pending_shop_remove_cost >= 0:
		if host.state.pending_shop_remove_cost > 0:
			if not host._spend_mp(host.state.pending_shop_remove_cost, "カード削除"):
				return
		else:
			host.state.flags["shop_free_remove_used"] = true
			host.state.log_event("レリック効果でカード削除が無料になった。")
		host.state.shop_remove_used += 1
		host.state.pending_shop_remove_cost = -1
	host.state.deck.remove_at(deck_index)
	host.state.log_event("カード『%s』を削除した。" % str(removed.get("name", "Unknown")))
	host._close_generic_subphase()

func choose_upgrade(index: int) -> void:
	if host.state.phase != "card_upgrade":
		return
	if index < 0 or index >= host.state.pending_upgrade_choices.size():
		host.state.log_event("そのカードは強化できない。")
		return
	var deck_index = int(host.state.pending_upgrade_choices[index])
	if deck_index < 0 or deck_index >= host.state.deck.size():
		host.state.log_event("強化対象が不正になった。")
		host._close_card_upgrade_subphase()
		return
	var before = host._ensure_dict(host.state.deck[deck_index]).duplicate(true)
	if before.get("upgrade") == null or bool(before.get("upgraded", false)):
		host.state.log_event("そのカードは強化できない。")
		host._refresh_card_upgrade_choices()
		return
	var after = host.data.upgrade_card(before)
	host.state.deck[deck_index] = after
	host.state.log_event("強化：%s" % host._card_upgrade_result_text(before, after))
	host.state.pending_upgrade_count = maxi(0, host.state.pending_upgrade_count - 1)
	if host.state.pending_upgrade_count <= 0:
		host._close_card_upgrade_subphase()
		return
	host._refresh_card_upgrade_choices()
	if host.state.pending_upgrade_choices.is_empty():
		host._close_card_upgrade_subphase()

func cancel_delete() -> void:
	if host.state.phase != "card_delete":
		return
	host.state.pending_shop_remove_cost = -1
	host.state.log_event("カード削除をやめた。")
	host._close_generic_subphase()

func cancel_upgrade() -> void:
	if host.state.phase != "card_upgrade":
		return
	if host.state.pending_return_phase == "shop" and bool(host.state.flags.get("shop_upgrade_used_this_visit", false)):
		var shop = host._ensure_dict(host.data.run_config.get("shop", {}))
		var upgrade_cost = int(shop.get("upgrade_cost_mp", 2))
		host.state.mp += upgrade_cost
		host.state.flags["shop_upgrade_used_this_visit"] = false
		host.state.log_event("カード強化をキャンセルし、MP %dを戻した。" % upgrade_cost)
	else:
		host.state.log_event("カード強化をキャンセルした。")
	host._close_card_upgrade_subphase()

func resolve_memory(choice_id: String) -> void:
	if host.state.phase != "memory_choice":
		return
	var boss = host._ensure_dict(host.state.pending_memory_boss)
	var options = host._ensure_dict(boss.get("victory_memory_choice", {}))
	var data_choice = host._ensure_dict(options.get(choice_id, {}))
	var spec_choice = memory_spec(choice_id)
	var effects = host._ensure_dict(spec_choice.get("effects", {}))
	if choice_id not in ["seal", "touch", "write"]:
		host.state.log_event("その記憶の扱いは選べない。")
		return
	host.state.log_event("%s: %s" % [str(spec_choice.get("label", choice_id)), str(spec_choice.get("subtext", ""))])
	for line_variant in host._ensure_array(spec_choice.get("response_lines", [])):
		host.state.log_event(str(line_variant))
	host._change_st(int(effects.get("st", 0)))
	var mp_delta = int(effects.get("mp", 0))
	if mp_delta != 0:
		host.state.mp += mp_delta
		host.state.log_event("MP %s%d。" % ["+" if mp_delta >= 0 else "", mp_delta])
	var touch_delta = int(effects.get("touch", 0))
	if touch_delta != 0:
		host.state.touch_count += touch_delta
		host.state.log_event("Touch %s%d。" % ["+" if touch_delta >= 0 else "", touch_delta])
	host._change_distortion(int(effects.get("distortion", 0)), str(spec_choice.get("label", choice_id)))
	for line_variant in host._ensure_array(spec_choice.get("effect_flavor_lines", [])):
		host.state.log_event(str(line_variant))
	host.state.memory_choices.append({"day": host.state.day, "choice": choice_id})
	host._add_flag("run_day%d_%s_chosen" % [host.state.day, choice_id])
	match choice_id:
		"seal":
			host._upgrade_random_cards(int(data_choice.get("upgrade_cards", 0)))
		"touch":
			_add_memory_flag(choice_id)
			host._add_card_to_deck(str(data_choice.get("get_card", "")), 1)
			host._add_random_curses(int(data_choice.get("add_curse", 0)))
		"write":
			_add_memory_flag(choice_id)
			host._grant_relic(str(data_choice.get("relic_id", "")))
	host.state.pending_memory_boss = {}
	host.state.phase = "night_map"
	host._advance_after_node()

func memory_spec(choice_id: String) -> Dictionary:
	var spec = host.data.memory_choice_for_day(host.state.day, host._content_loop_index())
	var choices = host._ensure_dict(spec.get("choices", {}))
	return host._ensure_dict(choices.get(choice_id, {})).duplicate(true)

func current_memory_data() -> Dictionary:
	return host.data.memory_choice_for_day(host.state.day, host._content_loop_index())

func _add_memory_flag(choice_id: String) -> void:
	var flag_id = _memory_flag_id(host.state.day, choice_id)
	if flag_id == "":
		return
	if host._is_tutorial_loop():
		host.state.flags[flag_id] = true
		host.state.log_event("フラグ『%s』を得た。" % flag_id)
	else:
		host._add_flag(flag_id)

func _memory_flag_id(day: int, choice_id: String) -> String:
	match choice_id:
		"touch":
			return {2: "mf_day2_touched_truth", 4: "mf_day4_contact_memory", 6: "mf_day6_touched_name"}.get(day, "")
		"write":
			return {2: "mf_day2_written_truth", 4: "mf_day4_written_record", 6: "mf_day6_written_room"}.get(day, "")
	return ""
