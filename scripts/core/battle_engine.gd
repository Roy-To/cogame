extends RefCounted
class_name BattleEngine

func play_card(host, index: int) -> void:
	if host.state.phase != "battle":
		return
	var battle = host._battle()
	var hand = host._ensure_array(battle.get("hand", []))
	if index < 0 or index >= hand.size():
		host.state.log_event("そのカードは手札にない。")
		return
	var card = host._ensure_dict(hand[index])
	if bool(card.get("locked", false)):
		host.state.log_event("『%s』は封鎖されていて使えない。" % str(card.get("name", "カード")))
		return
	if str(card.get("type", "")) == "power" and bool(host._ensure_dict(card.get("power", {})).get("unique", false)) and host._has_active_power(str(card.get("base_id", card.get("id", "")))):
		host.state.log_event("『%s』は既に発動している。" % str(card.get("name", "パワー")))
		return
	var target_blocked_reason = host._card_target_blocked_reason(card)
	if target_blocked_reason != "":
		host.state.log_event(target_blocked_reason)
		return
	var cost = int(card.get("cost", -1))
	if cost < 0:
		host.state.log_event("『%s』はプレイできない。" % str(card.get("name", "カード")))
		return
	if cost > int(battle.get("energy", 0)):
		host.state.log_event("エナジーが足りない。")
		return
	hand.remove_at(index)
	battle["hand"] = hand
	battle["energy"] = int(battle.get("energy", 0)) - cost
	battle["played_this_turn"] = int(battle.get("played_this_turn", 0)) + 1
	battle["attacks_played_this_turn"] = int(battle.get("attacks_played_this_turn", 0)) + (1 if str(card.get("type", "")) == "attack" else 0)
	battle["skills_played_this_turn"] = int(battle.get("skills_played_this_turn", 0)) + (1 if str(card.get("type", "")) == "skill" else 0)
	host.state.log_event("『%s』を使用。%s" % [str(card.get("name", "カード")), host._card_target_debug_text(card)])
	if str(card.get("type", "")) == "power":
		host._append_battle_card("exhaust_pile", card)
		host._activate_power(card)
		host._apply_relic_power_play_effects()
		host._handle_enemy_power_reactions()
		host._handle_power_card_played(card)
		host._flush_battle_backflows()
		host._sync_enemy_phase()
		host._update_enemy_intent()
		return
	host._queue_card_after_combat_effects(card)
	host._apply_battle_effects(host._ensure_array(card.get("effects", [])), "player", "enemy", card)
	if host.state.phase == "battle" and str(card.get("type", "")) == "skill":
		var skill_heal = host._relic_bonus_total("skill_play_heal_add")
		if skill_heal > 0:
			host._heal_side("player", skill_heal)
			host.state.log_event("レリック効果で HP +%d。" % skill_heal)
	host._handle_player_card_specials(card)
	if host.state.phase != "battle":
		return
	host._handle_power_card_played(card)
	if host.state.phase != "battle":
		return
	host._append_battle_card("exhaust_pile" if bool(card.get("exhaust", false)) else "discard_pile", card)
	host._flush_battle_backflows()
	host._sync_enemy_phase()
	host._update_enemy_intent()

func end_turn(host) -> void:
	if host.state.phase != "battle":
		return
	host._clear_leftover_energy()
	host._apply_hand_end_turn_effects()
	if host.state.phase != "battle":
		return
	host._discard_hand_all()
	host._handle_player_end_turn_specials()
	host._tick_statuses("player")
	host._tick_decaying_buffs("player")
	host._flush_battle_backflows()
	execute_enemy_turn(host)

func execute_enemy_turn(host) -> void:
	if host.state.phase != "battle":
		return
	var battle = host._battle()
	for index_variant in host._living_enemy_indices():
		if host.state.phase != "battle":
			return
		if not host._set_current_enemy_index(int(index_variant)):
			continue
		battle["enemy_block"] = 0
		host._write_enemy_mirror_to_current()
		host._sync_enemy_phase()
		var action_id = host._current_enemy_action_id()
		var action_data = host._current_enemy_action_data(action_id)
		var enemy_name = host._enemy_display_name(host._current_enemy_state())
		if action_id == "":
			host.state.log_event("%s は様子を見ている。" % enemy_name)
		else:
			host.state.log_event("%s の行動: %s" % [enemy_name, host._intent_text_for_action(action_id, action_data)])
			for effect_variant in host._ensure_array(action_data.get("effects", [])):
				host._apply_battle_effect(host._ensure_dict(effect_variant), "enemy", "player")
				if host.state.phase != "battle":
					return
			host._apply_enemy_action_specials(action_id)
			if host.state.phase != "battle":
				return
			host._flush_battle_backflows()
			battle["enemy_pattern_index"] = int(battle.get("enemy_pattern_index", 0)) + 1
		host._write_enemy_mirror_to_current()
		host._tick_statuses("enemy")
		host._tick_decaying_buffs("enemy")
		host._write_enemy_mirror_to_current()
	if host.state.hp <= 0:
		host._handle_defeat(host._enemy_group_name())
		return
	host._handle_enemy_turn_end_specials()
	if host.state.phase != "battle":
		return
	battle["turn"] = int(battle.get("turn", 1)) + 1
	host._begin_player_turn()
