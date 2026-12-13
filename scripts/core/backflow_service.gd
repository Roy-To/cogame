extends RefCounted

signal roll_resolved(kind: String, amount: int)

var _host_ref: WeakRef
var host:
	get:
		return _host_ref.get_ref()

func _init(run_director) -> void:
	_host_ref = weakref(run_director)

func apply_backflow_pressure(amount: int, reserve_for_next_battle: bool = false) -> void:
	if amount == 0:
		return
	var st_amount = amount * max(1, int(host.data.backflow_events.get("pressure_to_st_multiplier", 6)))
	change_st(st_amount, reserve_for_next_battle)
	host.state.log_event("逆流圧 %s%d。逆流値 %s%d。" % [
		"+" if amount >= 0 else "",
		amount,
		"+" if st_amount >= 0 else "",
		st_amount
	])

func change_st(amount: int, reserve_for_next_battle: bool = false) -> void:
	host.state.st = maxi(0, host.state.st + amount)
	host.state.log_event("逆流値 %s%d。" % ["+" if amount >= 0 else "", amount])
	while host.state.st >= 100:
		host.state.st -= 100
		request_backflow_roll(reserve_for_next_battle)

func resolve_pending_backflows() -> void:
	var count = maxi(0, host.state.pending_backflow_count)
	host.state.pending_backflow_count = 0
	for _i in range(count):
		enqueue_backflow_roll()

func request_backflow_roll(reserve_for_next_battle: bool = false) -> void:
	host.state.backflow_total_count += 1
	if host.state.phase == "battle" and not reserve_for_next_battle:
		host._battle()["pending_backflow_count"] = int(host._battle().get("pending_backflow_count", 0)) + 1
	elif reserve_for_next_battle and host.state.battle.get("kind", "") == "final":
		# The last battle has no successor. Its threshold still counts.
		return
	else:
		host.state.pending_backflow_count += 1
		host.state.log_event("逆流が次の戦闘に予約された。予約 ×%d。" % host.state.pending_backflow_count)

func flush_battle_backflows() -> void:
	if host.state.phase != "battle":
		return
	var count = maxi(0, int(host._battle().get("pending_backflow_count", 0)))
	host._battle()["pending_backflow_count"] = 0
	for _i in range(count):
		enqueue_backflow_roll()

func _mark_backflow_result(message: String, kind: String, amount: int) -> void:
	host.state.backflow_trigger_serial += 1
	host.state.last_backflow_result = message
	host.state.log_event("逆流: %s" % message)
	roll_resolved.emit(kind, amount)

func change_distortion(amount: int, reason: String = "") -> void:
	if amount == 0:
		return
	host.state.distortion = maxi(0, host.state.distortion + amount)
	if amount > 0:
		host.state.log_event("%s%s" % [reason + " " if reason != "" else "", "現実感が少し歪んだ。"])
	else:
		host.state.log_event("%s%s" % [reason + " " if reason != "" else "", "呼吸が整い、歪みが少し引いた。"])

func apply_enemy_distortion_risk(enemy: Dictionary) -> void:
	var chance = float(enemy.get("distortion_on_win_chance", 0.0))
	var amount = int(enemy.get("distortion_on_win_amount", 0))
	if chance <= 0.0 or amount <= 0:
		return
	if host.rng.randf() > chance:
		return
	change_distortion(amount, "%s の残滓が残った。" % str(enemy.get("name", "敵")))

func enqueue_backflow_roll() -> void:
	var day_key = _backflow_day_key()
	host.state.log_event("溢れ出た記憶で頭が割れるように痛い……")
	var weights = host._ensure_dict(host._ensure_dict(host.data.backflow_events.get("day_weights", {})).get(day_key, {}))
	if weights.is_empty():
		return
	var roll = host._weighted_key(weights)
	match roll:
		"mp_leak":
			var mp_amounts = host._ensure_array(host._ensure_dict(host.data.backflow_events.get("mp_leak_amount_by_day", {})).get(day_key, [1]))
			var amount = int(mp_amounts[host.rng.randi_range(0, mp_amounts.size() - 1)])
			var previous = host.state.mp
			host.state.mp = maxi(0, previous - amount)
			var lost = previous - host.state.mp
			var message = "思考が削れ、MP -%d。" % lost if lost else "思考が削れた。MP減少なし。"
			_mark_backflow_result(message, roll, lost)
		"vulnerable":
			host.battle_effects.add_status("player", "vulnerable", 2)
			_mark_backflow_result("呼吸が乱れた。脆弱 +2。", roll, 2)
		"weak":
			host.battle_effects.add_status("player", "weak", 2)
			_mark_backflow_result("手が震える。弱体 +2。", roll, 2)
		"sedate":
			host.battle_effects.add_status("player", "sedate", 1)
			_mark_backflow_result("思考が止まる。次ターンのエナジー -1。", roll, 1)
		"combat_curse":
			var curse_id = host.data.random_curse_id(host.rng)
			if curse_id != "":
				var configured_counts = host._ensure_array(host._ensure_dict(host.data.backflow_events.get("curse_counts_by_day", {})).get(day_key, [1]))
				var curse_count = 1
				if not configured_counts.is_empty():
					curse_count = maxi(1, int(configured_counts[host.rng.randi_range(0, configured_counts.size() - 1)]))
				host._add_battle_card(curse_id, "discard", false, curse_count)
				_mark_backflow_result("ノイズが混ざり、一時的な呪いが捨て札に%d枚加わった。" % curse_count, roll, curse_count)

func queue_pending_enemy_warp(warp: Dictionary) -> void:
	if warp.is_empty():
		return
	host.state.pending_enemy_warps.append(_normalize_enemy_warp(warp))
	host.state.pending_enemy_warp = host._ensure_dict(host.state.pending_enemy_warps[0]).duplicate(true)

func consume_pending_enemy_warp() -> Dictionary:
	if host.state.pending_enemy_warps.is_empty() and not host.state.pending_enemy_warp.is_empty():
		host.state.pending_enemy_warps.append(host.state.pending_enemy_warp.duplicate(true))
	var warp = {}
	if not host.state.pending_enemy_warps.is_empty():
		warp = host._ensure_dict(host.state.pending_enemy_warps.pop_front()).duplicate(true)
	host.state.pending_enemy_warp = host._ensure_dict(host.state.pending_enemy_warps[0]).duplicate(true) if not host.state.pending_enemy_warps.is_empty() else {}
	return warp

func clear_pending_enemy_warps() -> void:
	host.state.pending_enemy_warp = {}
	host.state.pending_enemy_warps = []

func queue_pending_forced_event(event_id: String) -> void:
	if event_id == "":
		return
	host.state.pending_forced_events.append(event_id)
	host.state.pending_forced_event_id = str(host.state.pending_forced_events[0])

func consume_pending_forced_event() -> String:
	if host.state.pending_forced_events.is_empty() and host.state.pending_forced_event_id != "":
		host.state.pending_forced_events.append(host.state.pending_forced_event_id)
	var event_id = ""
	if not host.state.pending_forced_events.is_empty():
		event_id = str(host.state.pending_forced_events.pop_front())
	host.state.pending_forced_event_id = str(host.state.pending_forced_events[0]) if not host.state.pending_forced_events.is_empty() else ""
	return event_id

func clear_pending_forced_events() -> void:
	host.state.pending_forced_event_id = ""
	host.state.pending_forced_events = []

func _backflow_day_key() -> String:
	return str(clampi(host.state.day, 1, 7))

func backflow_forced_events_for_day(day_key: String) -> Array:
	var by_day = host._ensure_dict(host.data.backflow_events.get("forced_events_by_day", {}))
	var ids = host._ensure_array(by_day.get(day_key, []))
	if ids.is_empty():
		return host._ensure_array(host.data.backflow_events.get("forced_events", []))
	return ids

func trigger_backflow_forced_event(event_id: String, prefix: String = "逆流") -> void:
	var resolution = host._ensure_dict(host._ensure_dict(host.data.backflow_events.get("forced_event_resolutions", {})).get(event_id, {}))
	var title = str(resolution.get("title", event_id))
	var text = str(resolution.get("text", ""))
	host.state.log_event("%sイベント: %s" % [prefix, title])
	if text != "":
		host.state.log_event(text)
	host._apply_effects(host._ensure_array(resolution.get("effects", [])))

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

func apply_pending_enemy_warp_to_battle(warp: Dictionary) -> void:
	var normalized = _normalize_enemy_warp(warp)
	if normalized.is_empty():
		return
	var block = int(normalized.get("block", 0))
	var fury = int(normalized.get("fury", 0))
	var reflect = int(normalized.get("reflect", 0))
	for index_variant in host._living_enemy_indices():
		if host._set_current_enemy_index(int(index_variant)):
			if block > 0:
				host.battle_effects.change_block("enemy", block)
			if fury > 0:
				host.battle_effects.add_status("enemy", "fury", fury)
			if reflect > 0:
				host.battle_effects.add_status("enemy", "reflect", reflect)
	host.state.log_event("逆流の歪みが敵に乗った。%s" % _enemy_warp_text(normalized))

func sync_pending_forced_event_aliases() -> void:
	if host.state.pending_forced_events.is_empty() and host.state.pending_forced_event_id != "":
		host.state.pending_forced_events.append(host.state.pending_forced_event_id)
	host.state.pending_forced_event_id = str(host.state.pending_forced_events[0]) if not host.state.pending_forced_events.is_empty() else ""
