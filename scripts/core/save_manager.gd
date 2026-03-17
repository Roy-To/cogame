extends RefCounted
class_name SaveManager

const SAVE_DIR = "user://saves"
const LEGACY_SAVE_PATH = "user://run_save.json"
const SLOT_COUNT = 3
const DEFAULT_SLOT = 1

var current_slot = DEFAULT_SLOT

func _init() -> void:
	_ensure_save_dir()
	_migrate_legacy_save_if_needed()

func set_current_slot(slot_id: int) -> void:
	current_slot = _sanitize_slot(slot_id)

func get_current_slot() -> int:
	return current_slot

func has_save(slot_id: int = -1) -> bool:
	return FileAccess.file_exists(_slot_path(slot_id))

func save_game(payload: Dictionary, slot_id: int = -1) -> bool:
	_ensure_save_dir()
	var resolved_slot = _sanitize_slot(slot_id if slot_id > 0 else current_slot)
	var path = _slot_path(resolved_slot)
	var temp_path = "%s.tmp" % path
	var wrapped = payload.duplicate(true)
	wrapped["slot_id"] = resolved_slot
	wrapped["updated_at_unix"] = int(Time.get_unix_time_from_system())
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	var file = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_warning("Failed to open save file for write: %s" % temp_path)
		return false
	file.store_string(JSON.stringify(wrapped))
	file.flush()
	file = null
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var rename_error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path), ProjectSettings.globalize_path(path))
	if rename_error != OK:
		push_warning("Failed to move temp save file into place: %s" % path)
		return false
	return true

func load_game(slot_id: int = -1) -> Dictionary:
	var resolved_slot = _sanitize_slot(slot_id if slot_id > 0 else current_slot)
	if not has_save(resolved_slot):
		return {}
	var text = FileAccess.get_file_as_string(_slot_path(resolved_slot))
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Failed to parse save file: %s" % _slot_path(resolved_slot))
		return {}
	return parsed

func delete_save(slot_id: int = -1) -> void:
	var resolved_slot = _sanitize_slot(slot_id if slot_id > 0 else current_slot)
	var path = _slot_path(resolved_slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var temp_path = "%s.tmp" % path
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))

func list_slots() -> Array:
	var results = []
	for slot_id in range(1, SLOT_COUNT + 1):
		results.append(slot_summary(slot_id))
	return results

func slot_summary(slot_id: int) -> Dictionary:
	var resolved_slot = _sanitize_slot(slot_id)
	if not has_save(resolved_slot):
		return {
			"slot_id": resolved_slot,
			"has_save": false,
			"label": "Empty",
			"updated_at_unix": 0
		}
	var payload = load_game(resolved_slot)
	var state = _ensure_dict(payload.get("state", {}))
	return {
		"slot_id": resolved_slot,
		"has_save": true,
		"label": "Loop %d / Day %d / %s" % [
			int(state.get("loop_index", payload.get("loop_index", 1))),
			int(state.get("day", 1)),
			str(state.get("phase", "day"))
		],
		"updated_at_unix": int(payload.get("updated_at_unix", 0)),
		"day": int(state.get("day", 1)),
		"phase": str(state.get("phase", "day")),
		"loop_index": int(state.get("loop_index", payload.get("loop_index", 1))),
		"hp": int(state.get("hp", 0)),
		"max_hp": int(state.get("max_hp", 0)),
		"mp": int(state.get("mp", 0)),
		"ap": int(state.get("ap", 0)),
		"bf": int(state.get("bf", 0)),
		"st": int(state.get("st", 0)),
		"ending_title": str(state.get("ending_title", "")),
		"last_message": str(state.get("last_message", ""))
	}

func _slot_path(slot_id: int = -1) -> String:
	var resolved_slot = _sanitize_slot(slot_id if slot_id > 0 else current_slot)
	return "%s/slot_%d.json" % [SAVE_DIR, resolved_slot]

func _sanitize_slot(slot_id: int) -> int:
	return clampi(slot_id, 1, SLOT_COUNT)

func _ensure_save_dir() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))

func _migrate_legacy_save_if_needed() -> void:
	if not FileAccess.file_exists(LEGACY_SAVE_PATH):
		return
	if has_save(DEFAULT_SLOT):
		return
	var legacy_text = FileAccess.get_file_as_string(LEGACY_SAVE_PATH)
	if legacy_text == "":
		return
	var legacy_file = FileAccess.open(_slot_path(DEFAULT_SLOT), FileAccess.WRITE)
	if legacy_file == null:
		return
	legacy_file.store_string(legacy_text)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LEGACY_SAVE_PATH))

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
