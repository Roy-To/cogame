extends SceneTree

const DataStore = preload("res://scripts/core/data_store.gd")

var data = DataStore.new()
var statuses = {}
var failures = []
var warnings = []

var allowed_missing_relics = {
	"rel_soft_shoes": true,
	"rel_bandage": true,
	"rel_student_badge": true,
	"rel_door_chain": true,
	"rel_keyring": true,
	"rel_mirror_tape": true
}

var pseudo_statuses = {
	"debuff": true,
	"fury": true
}

func _init() -> void:
	statuses = _ensure_dict(_load_json("res://data/statuses.json"))
	_check_duplicate_ids("cards+curses", data.all_cards)
	_check_duplicate_ids("relics", data.relics)
	_check_duplicate_ids("events", data.day_events + data.night_events)
	_check_duplicate_ids("enemies", data.enemies)
	_check_duplicate_ids("bosses", data.bosses)
	_check_starting_deck()
	_check_backflow_curses()
	_check_boss_route_refs()
	_check_all_payload_refs()
	if not warnings.is_empty():
		for warning in warnings:
			print("Data reference warning: %s" % warning)
	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		quit(1)
		return
	print("Data reference checks: ok")
	quit()

func _check_duplicate_ids(label: String, items: Array) -> void:
	var seen = {}
	for item_variant in items:
		var item = _ensure_dict(item_variant)
		var item_id = str(item.get("id", ""))
		if item_id == "":
			failures.append("%s contains item with empty id" % label)
			continue
		if seen.has(item_id):
			failures.append("%s contains duplicate id: %s" % [label, item_id])
		seen[item_id] = true

func _check_starting_deck() -> void:
	for card_id_variant in _ensure_array(data.run_config.get("starting_deck", [])):
		_require_card(str(card_id_variant), "run_config.starting_deck")

func _check_backflow_curses() -> void:
	for card_id_variant in _ensure_array(data.backflow_events.get("curses", [])):
		_require_card(str(card_id_variant), "backflow_events.curses")

func _check_boss_route_refs() -> void:
	for route_variant in _ensure_array(data.ending_rules.get("routes", [])):
		var route = _ensure_dict(route_variant)
		var boss_id = str(route.get("boss_id", ""))
		if boss_id != "" and not data.bosses_by_id.has(boss_id):
			failures.append("ending_rules route references missing boss_id: %s" % boss_id)

func _check_all_payload_refs() -> void:
	var payloads = [
		{"label": "cards", "value": data.cards},
		{"label": "curses", "value": data.curses},
		{"label": "relics", "value": data.relics},
		{"label": "events_day", "value": data.day_events},
		{"label": "events_night", "value": data.night_events},
		{"label": "enemies", "value": data.enemies},
		{"label": "bosses", "value": data.bosses},
		{"label": "backflow_events", "value": data.backflow_events},
		{"label": "ending_rules", "value": data.ending_rules},
		{"label": "memory_choices", "value": data.memory_choices}
	]
	for payload in payloads:
		_walk_refs(payload["value"], str(payload["label"]))

func _walk_refs(value, path: String) -> void:
	match typeof(value):
		TYPE_DICTIONARY:
			var dict = _ensure_dict(value)
			_check_ref_dict(dict, path)
			for key_variant in dict.keys():
				var key = str(key_variant)
				_walk_refs(dict[key_variant], "%s.%s" % [path, key])
		TYPE_ARRAY:
			var items = _ensure_array(value)
			for i in range(items.size()):
				_walk_refs(items[i], "%s[%d]" % [path, i])

func _check_ref_dict(dict: Dictionary, path: String) -> void:
	if dict.has("card_id"):
		_require_card(str(dict.get("card_id", "")), "%s.card_id" % path)
	if dict.has("get_card"):
		_require_card(str(dict.get("get_card", "")), "%s.get_card" % path)
	if dict.has("relic_id"):
		_require_relic(str(dict.get("relic_id", "")), "%s.relic_id" % path)
	if dict.has("boss_id"):
		_require_boss(str(dict.get("boss_id", "")), "%s.boss_id" % path)
	if dict.has("status"):
		_require_status(str(dict.get("status", "")), "%s.status" % path)
	if dict.has("next_event_id"):
		var next_event_id = str(dict.get("next_event_id", ""))
		if next_event_id != "" and next_event_id != "<null>":
			_require_event(next_event_id, "%s.next_event_id" % path)

func _require_card(card_id: String, path: String) -> void:
	if card_id == "":
		return
	if not data.cards_by_id.has(card_id):
		failures.append("%s references missing card_id: %s" % [path, card_id])

func _require_relic(relic_id: String, path: String) -> void:
	if relic_id == "":
		return
	if data.relics_by_id.has(relic_id):
		return
	if allowed_missing_relics.has(relic_id):
		warnings.append("%s references known unresolved relic_id: %s" % [path, relic_id])
		return
	failures.append("%s references missing relic_id: %s" % [path, relic_id])

func _require_boss(boss_id: String, path: String) -> void:
	if boss_id == "":
		return
	if not data.bosses_by_id.has(boss_id):
		failures.append("%s references missing boss_id: %s" % [path, boss_id])

func _require_event(event_id: String, path: String) -> void:
	if event_id == "":
		return
	if not data.events_by_id.has(event_id):
		failures.append("%s references missing event_id: %s" % [path, event_id])

func _require_status(status_id: String, path: String) -> void:
	if status_id == "":
		return
	if statuses.has(status_id) or pseudo_statuses.has(status_id):
		return
	failures.append("%s references missing status: %s" % [path, status_id])

func _load_json(path: String):
	if not FileAccess.file_exists(path):
		failures.append("Missing JSON file: %s" % path)
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed == null:
		failures.append("Failed to parse JSON: %s" % path)
		return {}
	return parsed

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
