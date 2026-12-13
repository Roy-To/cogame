extends RefCounted

var _host_ref: WeakRef
var host:
	get:
		return _host_ref.get_ref()

func _init(run_director) -> void:
	_host_ref = weakref(run_director)

func handle_player_turn_start_specials() -> void:
	for special_variant in host._active_enemy_specials():
		var special = host._ensure_dict(special_variant)
		match str(special.get("id", "")):
			"final_blank_each_turn":
				host._add_battle_card(str(special.get("card_id", "curse_blank")), "discard", false, 1)
				host.state.log_event("白紙の呪いが戦闘に紛れ込む。")
			"fiction_cleanse":
				var removed = 0
				for status_id in ["weak", "vulnerable"]:
					var before = host.battle_effects.status_value("enemy", status_id)
					if before > 0:
						host.battle_effects.remove_status("enemy", status_id)
						removed += before
				if removed > 0:
					host.state.log_event("理想の世界がひびを塗り潰した。")
				var block = int(special.get("block_each_turn", 0))
				if block > 0:
					host.battle_effects.change_block("enemy", block)
					host.state.log_event("理想の世界が敵を守る。")

func handle_player_end_turn_specials() -> void:
	for special_variant in host._active_enemy_specials():
		var special = host._ensure_dict(special_variant)
		if str(special.get("id", "")) == "pursuit_on_many_cards":
			if int(host._battle().get("played_this_turn", 0)) >= int(special.get("threshold", 5)):
				host.battle_effects.add_status("enemy", "pursuit", int(special.get("stack_per_trigger", 1)))
				host.state.log_event("敵の『追跡』が強まった。")

func handle_enemy_turn_end_specials() -> void:
	_record_player_damage_history()
	update_corridor_loop_after_turn()
	for special_variant in host._active_enemy_specials():
		var special = host._ensure_dict(special_variant)
		match str(special.get("id", "")):
			"task_deadline":
				_check_damage_window_special(special, "課題")
			"final_door_check":
				_check_damage_window_special(special, "扉")
	if host.state.phase == "battle":
		_trim_player_damage_history()

func prime_battle_special_state() -> void:
	if _battle_has_special("corridor_loop"):
		host._battle()["corridor_loop_active"] = true
		host._battle()["corridor_section_index"] = 0

func _battle_has_special(special_id: String) -> bool:
	for special_variant in host._active_enemy_specials():
		if str(host._ensure_dict(special_variant).get("id", "")) == special_id:
			return true
	return false

func handle_player_card_specials(card: Dictionary) -> void:
	if host.state.phase != "battle":
		return
	if not _card_deals_damage(card):
		return
	for special_variant in host._active_enemy_specials():
		var special = host._ensure_dict(special_variant)
		if str(special.get("id", "")) != "reflect_charge":
			continue
		var amount = int(special.get("charge_on_attack", 0))
		if _card_has_tag(card, "memory"):
			amount += int(special.get("extra_on_memory", 0))
		if amount > 0:
			host.battle_effects.add_status("enemy", "reflect", amount)
			host.state.log_event("鏡面に反射チャージ %d。" % amount)

func apply_enemy_action_specials(action_id: String) -> void:
	if action_id == "":
		return
	for special_variant in host._active_enemy_specials():
		var special = host._ensure_dict(special_variant)
		match str(special.get("id", "")):
			"reflect_charge":
				if action_id.ends_with("release"):
					var damage = reflect_release_damage(special)
					if damage > 0:
						host.state.log_event("溜め込まれた反射が弾ける。")
						host.battle_effects.deal_damage("enemy", "player", damage, 1)

func apply_enemy_damage_reduction(amount: int) -> int:
	if not bool(host._battle().get("corridor_loop_active", false)):
		return amount
	for special_variant in host._active_enemy_specials():
		var special = host._ensure_dict(special_variant)
		if str(special.get("id", "")) == "corridor_loop":
			return maxi(0, int(floor(float(amount) * (1.0 - float(special.get("dr_pct", 0.0))))))
	return amount

func apply_player_damage_modifiers(amount: int) -> int:
	var multiplier = 1.0
	var buffs = host.battle_effects.buff_map("player")
	if buffs.has("damage_taken_mul"):
		multiplier *= float(host._ensure_dict(buffs["damage_taken_mul"]).get("mul", 1.0))
	var adjusted = maxi(0, int(round(float(amount) * multiplier)))
	var first_hit_reduction = host.battle_traits.relic_bonus_total("first_hit_damage_reduction")
	if first_hit_reduction > 0 and not bool(host._battle().get("first_hit_reduction_used", false)):
		adjusted = maxi(0, adjusted - first_hit_reduction)
		host._battle()["first_hit_reduction_used"] = true
		if adjusted < amount:
			host.state.log_event("レリック効果で被ダメージ -%d。" % first_hit_reduction)
	return adjusted

func expire_start_of_player_turn_buffs() -> void:
	var buffs = host.battle_effects.buff_map("player")
	if buffs.has("damage_taken_mul"):
		buffs.erase("damage_taken_mul")
		host.battle_effects.set_buff_map("player", buffs)

func queue_card_after_combat_effects(card: Dictionary) -> void:
	var queued = host._ensure_array(host._battle().get("after_combat_effects", []))
	for effect in host._ensure_array(card.get("after_combat_effects", [])):
		queued.append(host._ensure_dict(effect).duplicate(true))
	host._battle()["after_combat_effects"] = queued

func apply_after_combat_effects(battle_snapshot: Dictionary) -> void:
	var effects = host._ensure_array(battle_snapshot.get("after_combat_effects", []))
	if effects.is_empty():
		return
	host.state.log_event("戦闘後の余波が残る。")
	# The encounter still exists while its snapshot is settled. It will be
	# discarded next, so these rolls belong to the next battle's queue.
	host._apply_effects(effects, true)

func _record_player_damage_history() -> void:
	var battle = host._battle()
	battle["special_cycle_turns"] = int(battle.get("special_cycle_turns", 0)) + 1
	var history = host._ensure_array(battle.get("player_damage_history", []))
	history.append(int(battle.get("turn_player_damage", 0)))
	battle["player_damage_history"] = history

func _trim_player_damage_history() -> void:
	var max_window = 1
	for special_variant in host._active_enemy_specials():
		var special = host._ensure_dict(special_variant)
		max_window = maxi(max_window, int(special.get("window", 1)))
	var history = host._ensure_array(host._battle().get("player_damage_history", []))
	while history.size() > max_window:
		history.remove_at(0)
	host._battle()["player_damage_history"] = history

func _recent_player_damage(window: int) -> int:
	var history = host._ensure_array(host._battle().get("player_damage_history", []))
	var total = 0
	for i in range(maxi(0, history.size() - window), history.size()):
		total += int(history[i])
	return total

func _check_damage_window_special(special: Dictionary, label: String) -> void:
	var cycle = maxi(1, int(special.get("cycle", special.get("window", 1))))
	var elapsed = int(host._battle().get("special_cycle_turns", 0))
	if elapsed <= 0 or elapsed % cycle != 0:
		return
	var window = maxi(1, int(special.get("window", 1)))
	var total = _recent_player_damage(window)
	var required = int(special.get("damage_req", 0))
	if total >= required:
		host.state.log_event("%sの節目を押し切った。(%d/%d)" % [label, total, required])
		return
	host.state.log_event("%sを押し返せず、反動を受けた。(%d/%d)" % [label, total, required])
	host._apply_effects(host._ensure_array(special.get("fail_effects", [])))

func update_corridor_loop_after_turn() -> void:
	if not bool(host._battle().get("corridor_loop_active", false)):
		return
	for special_variant in host._active_enemy_specials():
		var special = host._ensure_dict(special_variant)
		if str(special.get("id", "")) != "corridor_loop":
			continue
		if int(host._battle().get("turn_player_damage", 0)) >= int(special.get("remove_if_turn_damage_ge", 999)):
			host._battle()["corridor_loop_active"] = false
			host.state.log_event("廊下の反復が解け、出口が見えた。")
			return
		var sections = host._ensure_array(special.get("sections", []))
		if not sections.is_empty():
			host._battle()["corridor_section_index"] = (int(host._battle().get("corridor_section_index", 0)) + 1) % sections.size()
		return

# Read the schedule before drawing. The actual card is chosen only at turn start.
func card_lock_limit() -> int:
	for special_variant in host._active_enemy_specials():
		var special = host._ensure_dict(special_variant)
		if str(special.get("id", "")) != "card_locking":
			continue
		var turn = int(host._battle().get("turn", 1))
		var every = maxi(1, int(special.get("lock_every", 1)))
		return maxi(0, int(special.get("lock_count", 1))) if turn % every == 0 else 0
	return 0

func apply_card_locking_turn_start() -> void:
	var lock_count = card_lock_limit()
	if lock_count <= 0:
		return
	var hand = host._ensure_array(host._battle().get("hand", []))
	var candidates = []
	for i in range(hand.size()):
		if not bool(host._ensure_dict(hand[i]).get("locked", false)):
			candidates.append(i)
	for _i in range(mini(lock_count, candidates.size())):
		var pick = host.rng.randi_range(0, candidates.size() - 1)
		var hand_index = int(candidates[pick])
		candidates.remove_at(pick)
		var card = host._ensure_dict(hand[hand_index]).duplicate(true)
		card["locked"] = true
		hand[hand_index] = card
	host._battle()["hand"] = hand
	host.state.log_event("鍵束の音で手札が封鎖された。")

func try_unlock_locked_cards_from_block() -> void:
	for special_variant in host._active_enemy_specials():
		var special = host._ensure_dict(special_variant)
		if str(special.get("id", "")) != "card_locking":
			continue
		var requirement = maxi(1, int(special.get("unlock_block_req", 1)))
		var unlock_count = maxi(1, int(special.get("unlock_count", 1)))
		var available_tiers = int(floor(float(int(host._battle().get("player_block", 0))) / float(requirement)))
		var used_tiers = int(host._battle().get("lock_unlock_tiers_used", 0))
		if available_tiers <= used_tiers:
			return
		var to_unlock = (available_tiers - used_tiers) * unlock_count
		var unlocked = unlock_locked_cards(to_unlock)
		if unlocked > 0:
			host._battle()["lock_unlock_tiers_used"] = used_tiers + (available_tiers - used_tiers)
			host.state.log_event("呼吸を整えて封鎖をこじ開けた。")
		return

func unlock_locked_cards(count: int) -> int:
	var hand = host._ensure_array(host._battle().get("hand", []))
	var unlocked = 0
	for i in range(hand.size()):
		if unlocked >= count:
			break
		var card = host._ensure_dict(hand[i])
		if not bool(card.get("locked", false)):
			continue
		var updated = card.duplicate(true)
		updated.erase("locked")
		hand[i] = updated
		unlocked += 1
	host._battle()["hand"] = hand
	return unlocked

func reflect_release_damage(special: Dictionary) -> int:
	var charges = host.battle_effects.status_value("enemy", "reflect")
	if charges <= 0:
		return 0
	var damage = mini(int(special.get("dmg_cap", 30)), charges * int(special.get("dmg_per_charge", 3)))
	var keep = maxi(0, charges - maxi(1, int(special.get("release_every", 1))))
	if keep > 0:
		var statuses = host._status_map("enemy")
		statuses["reflect"] = keep
		host.battle_effects.set_status_map("enemy", statuses)
	else:
		host.battle_effects.remove_status("enemy", "reflect")
	return damage

func special_intent_parts(action_id: String) -> Array:
	var parts = []
	for special_variant in host._active_enemy_specials():
		var special = host._ensure_dict(special_variant)
		match str(special.get("id", "")):
			"reflect_charge":
				if action_id.ends_with("release"):
					var damage = _reflect_preview_damage(special)
					if damage > 0:
						parts.append("反射%dダメージ" % damage)
			"card_locking":
				if action_id.find("lock") >= 0:
					parts.append("手札封鎖は%dターンごと" % maxi(1, int(special.get("lock_every", 1))))
	return parts

func _reflect_preview_damage(special: Dictionary) -> int:
	var charges = host.battle_effects.status_value("enemy", "reflect")
	if charges <= 0:
		return 0
	return mini(int(special.get("dmg_cap", 30)), charges * int(special.get("dmg_per_charge", 3)))

func battle_special_summary() -> String:
	if host.state.phase != "battle":
		return "なし"
	var parts = []
	if bool(host._battle().get("corridor_loop_active", false)):
		parts.append("corridor DR")
	var locked = 0
	for card_variant in host._ensure_array(host._battle().get("hand", [])):
		if bool(host._ensure_dict(card_variant).get("locked", false)):
			locked += 1
	if locked > 0:
		parts.append("locked:%d" % locked)
	var reflect = host.battle_effects.status_value("enemy", "reflect")
	if reflect > 0:
		parts.append("reflect:%d" % reflect)
	var recent = host._ensure_array(host._battle().get("player_damage_history", []))
	if not recent.is_empty():
		parts.append("recent_dmg:%s" % JSON.stringify(recent))
	return "なし" if parts.is_empty() else ", ".join(parts)

func _card_has_tag(card: Dictionary, tag: String) -> bool:
	return host._ensure_array(card.get("tags", [])).has(tag)

func _card_deals_damage(card: Dictionary) -> bool:
	for effect_variant in host._ensure_array(card.get("effects", [])):
		if str(host._ensure_dict(effect_variant).get("op", "")) == "hp_damage":
			return true
	return false

func sanitize_battle_card(card_variant) -> Dictionary:
	var card = host._ensure_dict(card_variant).duplicate(true)
	card.erase("locked")
	return card
