extends RefCounted
class_name RunState

const MAX_DAY = 7
const RUN_MODE_NORMAL = "normal"
const RUN_MODE_HARD = "hard"

var day = 1
var phase = "day"
var hp = 70
var max_hp = 70
var mp = 18
var distortion = 0
var energy = 3
var st = 0
var loop_index = 1
var run_mode = RUN_MODE_NORMAL
var tutorial_mode = false
var tutorial_hints_seen = {}
var retire_count = 0
var escape_score = 0
var touch_count = 0
var current_book_id = ""
var current_book_progress = 0
var book_progress = {}
var completed_books = []
var memory_choices = []

var deck = []
var relics = []
var flags = {}
var seen_events = {}

var day_actions_left = 2
var day_actions_used = []
var day_action_cancel_snapshot = {}

var night_nodes = []
var night_frontier = []
var current_node_index = 0

var current_event = {}
var pending_return_phase = ""
var pending_advance_node = false

var pending_card_choices = []
var pending_relic_choices = []
var pending_delete_choices = []
var pending_upgrade_choices = []
var pending_upgrade_count = 0
var shop_card_offers = []
var shop_relic_offers = []
var shop_remove_used = 0
var pending_shop_remove_cost = -1
var pending_memory_boss = {}

var pending_forced_event_id = ""
var pending_enemy_warp = {}
var pending_forced_events = []
var pending_enemy_warps = []
var pending_backflow_count = 0
var backflow_total_count = 0
var backflow_trigger_serial = 0
var last_backflow_result = ""
var enemy_defeat_effect_serial = 0
var last_enemy_defeat_effect = {}
var pending_enemy_defeat_effects = []

var night_start_heal_bonus = 0
var first_battle_block_bonus = 0
var reward_choice_bonus = 0
var elite_reward_boost = 0

var battle = {}

var ending_id = ""
var ending_title = ""
var ending_text = ""
var final_route_id = ""
var final_route_locked = ""
var active_play_seconds = 0.0
var phase_play_seconds = {}
var run_battle_count = 0
var run_battle_kinds = {}

var log = []
var last_message = ""

func reset(config: Dictionary, starting_deck: Array, new_loop_index: int, persistent_flags: Dictionary, new_tutorial_mode = null, new_run_mode = RUN_MODE_NORMAL) -> void:
	var player = _ensure_dict(config.get("player", {}))
	day = 1
	phase = "day"
	max_hp = int(player.get("max_hp", 70))
	hp = int(player.get("start_hp", max_hp))
	mp = int(player.get("start_mp", 18))
	distortion = 0
	energy = 3
	st = 0
	loop_index = new_loop_index
	run_mode = _sanitize_run_mode(new_run_mode, RUN_MODE_NORMAL)
	tutorial_mode = new_loop_index == 1 if new_tutorial_mode == null else bool(new_tutorial_mode)
	tutorial_hints_seen = {}
	retire_count = 0
	escape_score = 0
	touch_count = 0
	current_book_id = ""
	current_book_progress = 0
	book_progress = {}
	completed_books = []
	memory_choices = []
	deck = []
	for card in starting_deck:
		deck.append(_clone(card))
	relics = []
	flags = _clone(persistent_flags)
	seen_events = {}
	day_actions_left = 2
	day_actions_used = []
	day_action_cancel_snapshot = {}
	night_nodes = []
	night_frontier = []
	current_node_index = 0
	current_event = {}
	pending_return_phase = ""
	pending_advance_node = false
	pending_card_choices = []
	pending_relic_choices = []
	pending_delete_choices = []
	pending_upgrade_choices = []
	pending_upgrade_count = 0
	shop_card_offers = []
	shop_relic_offers = []
	shop_remove_used = 0
	pending_shop_remove_cost = -1
	pending_memory_boss = {}
	pending_forced_event_id = ""
	pending_enemy_warp = {}
	pending_forced_events = []
	pending_enemy_warps = []
	pending_backflow_count = 0
	backflow_total_count = 0
	backflow_trigger_serial = 0
	last_backflow_result = ""
	enemy_defeat_effect_serial = 0
	last_enemy_defeat_effect = {}
	pending_enemy_defeat_effects = []
	night_start_heal_bonus = 0
	first_battle_block_bonus = 0
	reward_choice_bonus = 0
	elite_reward_boost = 0
	battle = {}
	ending_id = ""
	ending_title = ""
	ending_text = ""
	final_route_id = ""
	final_route_locked = ""
	active_play_seconds = 0.0
	phase_play_seconds = {}
	run_battle_count = 0
	run_battle_kinds = {}
	log = []
	last_message = "昼の生活と、夜の夢がまた始まる。"
	log_event(last_message)

func log_event(text: String) -> void:
	last_message = text
	log.append("Loop %d Day %d: %s" % [loop_index, day, text])
	if log.size() > 48:
		log.remove_at(0)

func to_dict() -> Dictionary:
	var next_forced_event_id = pending_forced_event_id
	if not pending_forced_events.is_empty():
		next_forced_event_id = str(pending_forced_events[0])
	var next_enemy_warp = _clone(pending_enemy_warp)
	if not pending_enemy_warps.is_empty():
		next_enemy_warp = _clone(_ensure_dict(pending_enemy_warps[0]))
	return {
		"day": day,
		"phase": phase,
		"hp": hp,
		"max_hp": max_hp,
		"mp": mp,
		"distortion": distortion,
		"energy": energy,
		"st": st,
		"loop_index": loop_index,
		"run_mode": run_mode,
		"tutorial_mode": tutorial_mode,
		"tutorial_hints_seen": _clone(tutorial_hints_seen),
		"retire_count": retire_count,
		"escape_score": escape_score,
		"touch_count": touch_count,
		"current_book_id": current_book_id,
		"current_book_progress": current_book_progress,
		"book_progress": _clone(book_progress),
		"completed_books": _clone(completed_books),
		"memory_choices": _clone(memory_choices),
		"deck": _clone(deck),
		"relics": _clone(relics),
		"flags": _clone(flags),
		"seen_events": _clone(seen_events),
		"day_actions_left": day_actions_left,
		"day_actions_used": _clone(day_actions_used),
		"day_action_cancel_snapshot": _clone(day_action_cancel_snapshot),
		"night_nodes": _clone(night_nodes),
		"night_frontier": _clone(night_frontier),
		"current_node_index": current_node_index,
		"current_event": _clone(current_event),
		"pending_return_phase": pending_return_phase,
		"pending_advance_node": pending_advance_node,
		"pending_card_choices": _clone(pending_card_choices),
		"pending_relic_choices": _clone(pending_relic_choices),
		"pending_delete_choices": _clone(pending_delete_choices),
		"pending_upgrade_choices": _clone(pending_upgrade_choices),
		"pending_upgrade_count": pending_upgrade_count,
		"shop_card_offers": _clone(shop_card_offers),
		"shop_relic_offers": _clone(shop_relic_offers),
		"shop_remove_used": shop_remove_used,
		"pending_shop_remove_cost": pending_shop_remove_cost,
		"pending_memory_boss": _clone(pending_memory_boss),
		"pending_forced_event_id": next_forced_event_id,
		"pending_enemy_warp": next_enemy_warp,
		"pending_forced_events": _clone(pending_forced_events),
		"pending_enemy_warps": _clone(pending_enemy_warps),
		"pending_backflow_count": pending_backflow_count,
		"backflow_total_count": backflow_total_count,
		"backflow_trigger_serial": backflow_trigger_serial,
		"last_backflow_result": last_backflow_result,
		"enemy_defeat_effect_serial": enemy_defeat_effect_serial,
		"last_enemy_defeat_effect": _clone(last_enemy_defeat_effect),
		"pending_enemy_defeat_effects": _clone(pending_enemy_defeat_effects),
		"night_start_heal_bonus": night_start_heal_bonus,
		"first_battle_block_bonus": first_battle_block_bonus,
		"reward_choice_bonus": reward_choice_bonus,
		"elite_reward_boost": elite_reward_boost,
		"battle": _clone(battle),
		"ending_id": ending_id,
		"ending_title": ending_title,
		"ending_text": ending_text,
		"final_route_id": final_route_id,
		"final_route_locked": final_route_locked,
		"active_play_seconds": active_play_seconds,
		"phase_play_seconds": _clone(phase_play_seconds),
		"run_battle_count": run_battle_count,
		"run_battle_kinds": _clone(run_battle_kinds),
		"log": _clone(log),
		"last_message": last_message
	}

func from_dict(payload: Dictionary) -> void:
	day = int(payload.get("day", 1))
	phase = str(payload.get("phase", "day"))
	hp = int(payload.get("hp", 70))
	max_hp = int(payload.get("max_hp", 70))
	mp = int(payload.get("mp", 18))
	distortion = int(payload.get("distortion", 0))
	energy = int(payload.get("energy", 3))
	st = int(payload.get("st", 0))
	loop_index = int(payload.get("loop_index", 1))
	run_mode = _sanitize_run_mode(payload.get("run_mode", RUN_MODE_HARD), RUN_MODE_HARD)
	tutorial_mode = bool(payload.get("tutorial_mode", loop_index == 1))
	tutorial_hints_seen = _clone(_ensure_dict(payload.get("tutorial_hints_seen", {})))
	retire_count = int(payload.get("retire_count", 0))
	escape_score = int(payload.get("escape_score", 0))
	touch_count = int(payload.get("touch_count", 0))
	current_book_id = str(payload.get("current_book_id", ""))
	current_book_progress = int(payload.get("current_book_progress", 0))
	book_progress = _clone(_ensure_dict(payload.get("book_progress", {})))
	if book_progress.is_empty() and current_book_id != "":
		book_progress[current_book_id] = current_book_progress
	completed_books = _clone(_ensure_array(payload.get("completed_books", [])))
	memory_choices = _clone(_ensure_array(payload.get("memory_choices", [])))
	deck = _clone(_ensure_array(payload.get("deck", [])))
	relics = _clone(_ensure_array(payload.get("relics", [])))
	flags = _clone(_ensure_dict(payload.get("flags", {})))
	seen_events = _clone(_ensure_dict(payload.get("seen_events", {})))
	day_actions_left = int(payload.get("day_actions_left", 2))
	day_actions_used = _clone(_ensure_array(payload.get("day_actions_used", [])))
	day_action_cancel_snapshot = _clone(_ensure_dict(payload.get("day_action_cancel_snapshot", {})))
	night_nodes = _clone(_ensure_array(payload.get("night_nodes", [])))
	night_frontier = _clone(_ensure_array(payload.get("night_frontier", [])))
	current_node_index = int(payload.get("current_node_index", 0))
	if night_frontier.is_empty():
		for i in range(night_nodes.size()):
			var node = _ensure_dict(night_nodes[i])
			if bool(node.get("available", false)):
				night_frontier.append(i)
	if night_frontier.is_empty() and current_node_index >= 0 and current_node_index < night_nodes.size():
		night_frontier.append(current_node_index)
	current_event = _clone(_ensure_dict(payload.get("current_event", {})))
	pending_return_phase = str(payload.get("pending_return_phase", ""))
	pending_advance_node = bool(payload.get("pending_advance_node", false))
	pending_card_choices = _clone(_ensure_array(payload.get("pending_card_choices", [])))
	pending_relic_choices = _clone(_ensure_array(payload.get("pending_relic_choices", [])))
	pending_delete_choices = _clone(_ensure_array(payload.get("pending_delete_choices", [])))
	pending_upgrade_choices = _clone(_ensure_array(payload.get("pending_upgrade_choices", [])))
	pending_upgrade_count = maxi(0, int(payload.get("pending_upgrade_count", 0)))
	shop_card_offers = _clone(_ensure_array(payload.get("shop_card_offers", [])))
	shop_relic_offers = _clone(_ensure_array(payload.get("shop_relic_offers", [])))
	shop_remove_used = int(payload.get("shop_remove_used", 0))
	pending_shop_remove_cost = int(payload.get("pending_shop_remove_cost", -1))
	pending_memory_boss = _clone(_ensure_dict(payload.get("pending_memory_boss", {})))
	pending_forced_event_id = str(payload.get("pending_forced_event_id", ""))
	pending_enemy_warp = _clone(_ensure_dict(payload.get("pending_enemy_warp", {})))
	pending_forced_events = _clone(_ensure_array(payload.get("pending_forced_events", [])))
	pending_enemy_warps = _clone(_ensure_array(payload.get("pending_enemy_warps", [])))
	pending_backflow_count = maxi(0, int(payload.get("pending_backflow_count", 0)))
	backflow_total_count = maxi(0, int(payload.get("backflow_total_count", int(payload.get("backflow_trigger_serial", 0)) + pending_backflow_count)))
	backflow_trigger_serial = maxi(0, int(payload.get("backflow_trigger_serial", 0)))
	last_backflow_result = str(payload.get("last_backflow_result", ""))
	enemy_defeat_effect_serial = maxi(0, int(payload.get("enemy_defeat_effect_serial", 0)))
	last_enemy_defeat_effect = _clone(_ensure_dict(payload.get("last_enemy_defeat_effect", {})))
	pending_enemy_defeat_effects = _clone(_ensure_array(payload.get("pending_enemy_defeat_effects", [])))
	if pending_forced_events.is_empty() and pending_forced_event_id != "":
		pending_forced_events.append(pending_forced_event_id)
	if pending_enemy_warps.is_empty() and not pending_enemy_warp.is_empty():
		pending_enemy_warps.append(_clone(pending_enemy_warp))
	night_start_heal_bonus = int(payload.get("night_start_heal_bonus", 0))
	first_battle_block_bonus = int(payload.get("first_battle_block_bonus", 0))
	reward_choice_bonus = int(payload.get("reward_choice_bonus", 0))
	elite_reward_boost = int(payload.get("elite_reward_boost", 0))
	battle = _clone(_ensure_dict(payload.get("battle", {})))
	ending_id = str(payload.get("ending_id", ""))
	ending_title = str(payload.get("ending_title", ""))
	ending_text = str(payload.get("ending_text", ""))
	final_route_id = str(payload.get("final_route_id", ""))
	final_route_locked = str(payload.get("final_route_locked", final_route_id))
	active_play_seconds = maxf(0.0, float(payload.get("active_play_seconds", 0.0)))
	phase_play_seconds = _clone(_ensure_dict(payload.get("phase_play_seconds", {})))
	run_battle_count = maxi(0, int(payload.get("run_battle_count", 0)))
	run_battle_kinds = _clone(_ensure_dict(payload.get("run_battle_kinds", {})))
	log = _clone(_ensure_array(payload.get("log", [])))
	last_message = str(payload.get("last_message", ""))

func _clone(value):
	if typeof(value) == TYPE_DICTIONARY or typeof(value) == TYPE_ARRAY:
		return value.duplicate(true)
	return value

func _sanitize_run_mode(value, fallback: String) -> String:
	var candidate = str(value).to_lower()
	if candidate == RUN_MODE_NORMAL or candidate == RUN_MODE_HARD:
		return candidate
	return fallback

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
