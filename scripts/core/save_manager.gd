extends RefCounted
class_name SaveManager

const PhaseRegistryClass = preload("res://scripts/core/phase_registry.gd")
const RunStateClass = preload("res://scripts/core/run_state.gd")

const SAVE_DIR = "user://saves"
const LEGACY_SAVE_PATH = "user://run_save.json"
const SLOT_COUNT = 1
const MAX_SLOT_ID = 99
const DEFAULT_SLOT = 1
const SAVE_VERSION = 11

var current_slot = DEFAULT_SLOT
var suppress_recovery_warning = false

var _save_dir: String
var _legacy_save_path: String

func _init(save_dir: String = SAVE_DIR, legacy_path: String = LEGACY_SAVE_PATH) -> void:
	_save_dir = save_dir
	_legacy_save_path = legacy_path
	_ensure_save_dir()
	_migrate_legacy_save_if_needed()

func set_current_slot(slot_id: int) -> void:
	current_slot = _sanitize_slot(slot_id)

func get_current_slot() -> int:
	return current_slot

func has_save(slot_id: int = -1) -> bool:
	var resolved_slot = _sanitize_slot(slot_id if slot_id > 0 else current_slot)
	return _is_semantically_valid_save(_read_save_dictionary(_slot_path(resolved_slot))) or _is_semantically_valid_save(_read_save_dictionary(_backup_slot_path(resolved_slot)))

func has_newer_save(slot_id: int) -> bool:
	return _has_future_version(_read_save_dictionary(_slot_path(slot_id))) or _has_future_version(_read_save_dictionary(_backup_slot_path(slot_id)))

func save_game(payload: Dictionary, slot_id: int = -1) -> bool:
	_ensure_save_dir()
	var resolved_slot = _sanitize_slot(slot_id if slot_id > 0 else current_slot)
	var path = _slot_path(resolved_slot)
	if _has_future_version(payload) or has_newer_save(resolved_slot):
		push_warning("Refusing to overwrite a save created by a newer version in slot %d." % resolved_slot)
		return false
	if not _is_semantically_valid_save(payload):
		push_warning("Refusing to write an invalid save payload for slot %d." % resolved_slot)
		return false
	var temp_path = _temp_slot_path(resolved_slot)
	var wrapped = normalize_payload(payload, resolved_slot)
	if wrapped.is_empty():
		return false
	var updated_at = int(Time.get_unix_time_from_system())
	wrapped["updated_at_unix"] = updated_at
	var meta = _ensure_dict(wrapped.get("meta", {}))
	meta["updated_at_unix"] = updated_at
	wrapped["meta"] = meta
	var save_text = JSON.stringify(wrapped)
	_remove_stale_temp_files(resolved_slot)
	return _write_staged_save(path, temp_path, save_text)

func load_game(slot_id: int = -1) -> Dictionary:
	var resolved_slot = _sanitize_slot(slot_id if slot_id > 0 else current_slot)
	if not _has_save_files(resolved_slot):
		return {}
	var path = _slot_path(resolved_slot)
	var parsed = _read_save_dictionary(path)
	if not _is_semantically_valid_save(parsed):
		var backup_path = _backup_slot_path(resolved_slot)
		parsed = _read_save_dictionary(backup_path)
		if not _is_semantically_valid_save(parsed):
			push_warning("Failed to validate save and backup for slot %d" % resolved_slot)
			return {}
		if not suppress_recovery_warning:
			push_warning("Recovered slot %d from backup save." % resolved_slot)
	return normalize_payload(parsed, resolved_slot)

func delete_save(slot_id: int = -1) -> void:
	var resolved_slot = _sanitize_slot(slot_id if slot_id > 0 else current_slot)
	var path = _slot_path(resolved_slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var backup_path = _backup_slot_path(resolved_slot)
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
	_remove_stale_temp_files(resolved_slot)

func list_slots() -> Array:
	var results = []
	for slot_id in range(1, SLOT_COUNT + 1):
		results.append(slot_summary(slot_id))
	return results

func slot_summary(slot_id: int) -> Dictionary:
	var resolved_slot = _sanitize_slot(slot_id)
	if not _has_save_files(resolved_slot):
		return {
			"slot_id": resolved_slot,
			"has_save": false,
			"has_files": false,
			"is_corrupt": false,
			"label": "Empty",
			"updated_at_unix": 0
		}
	var primary = _read_save_dictionary(_slot_path(resolved_slot))
	var backup = _read_save_dictionary(_backup_slot_path(resolved_slot))
	if _has_future_version(primary) or _has_future_version(backup):
		return {
			"slot_id": resolved_slot, "has_files": true, "has_save": false,
			"has_newer_save": true, "is_corrupt": false, "label": "Newer"
		}
	var recover = not _is_semantically_valid_save(primary)
	if recover and not _is_semantically_valid_save(backup):
		return {
			"slot_id": resolved_slot,
			"has_save": false,
			"has_files": true,
			"is_corrupt": true,
			"label": "Corrupt",
			"updated_at_unix": 0
		}
	var payload = normalize_payload(backup if recover else primary, resolved_slot)
	var meta = _ensure_dict(payload.get("meta", {}))
	return {
		"slot_id": resolved_slot,
		"from_backup": recover,
		"has_save": true,
		"has_files": true,
		"is_corrupt": false,
		"label": "Loop %d / Day %d / %s" % [
			int(meta.get("display_loop", 1)),
			int(meta.get("day", 1)),
			str(meta.get("phase", "day"))
		],
		"updated_at_unix": int(meta.get("updated_at_unix", payload.get("updated_at_unix", 0))),
		"day": int(meta.get("day", 1)),
		"phase": str(meta.get("phase", "day")),
		"loop_index": int(meta.get("loop_index", 1)),
		"run_mode": str(meta.get("run_mode", "hard")),
		"completed_loops": int(meta.get("completed_loops", 0)),
		"display_loop": int(meta.get("display_loop", 1)),
		"hp": int(meta.get("hp", 0)),
		"max_hp": int(meta.get("max_hp", 0)),
		"mp": int(meta.get("mp", 0)),
		"touch_count": int(meta.get("touch_count", 0)),
		"st": int(meta.get("st", 0)),
		"pending_backflow_count": int(meta.get("pending_backflow_count", 0)),
		"backflow_total_count": int(meta.get("backflow_total_count", 0)),
		"ending_title": str(meta.get("ending_title", "")),
		"active_play_seconds": float(meta.get("active_play_seconds", 0.0)),
		"run_battle_count": int(meta.get("run_battle_count", 0)),
		"last_message": str(meta.get("last_message", ""))
	}

func normalize_payload(payload: Dictionary, slot_id: int = DEFAULT_SLOT) -> Dictionary:
	if _has_future_version(payload):
		return {}
	var resolved_slot = _sanitize_slot(slot_id)
	if payload.has("run"):
		var run_payload = _ensure_dict(payload.get("run", {})).duplicate(true)
		run_payload.erase("ap")
		run_payload["run_mode"] = _normalize_run_mode(run_payload.get("run_mode", "hard"), "hard")
		var profile = _ensure_dict(payload.get("profile", {})).duplicate(true)
		profile["loop_index"] = int(profile.get("loop_index", run_payload.get("loop_index", payload.get("loop_index", 1))))
		profile["persistent_memory_flags"] = _ensure_dict(profile.get("persistent_memory_flags", payload.get("persistent_memory_flags", {}))).duplicate(true)
		profile["tutorial_cleared"] = bool(profile.get("tutorial_cleared", false))
		profile["tutorial_unlocked"] = bool(profile.get("tutorial_unlocked", false))
		profile["seen_endings"] = _unique_string_array(_ensure_array(profile.get("seen_endings", [])))
		var migrated_seen_event_ids = _ensure_array(profile.get("seen_event_ids", []))
		if migrated_seen_event_ids.is_empty():
			migrated_seen_event_ids = _ensure_dict(run_payload.get("seen_events", {})).keys()
		profile["seen_event_ids"] = _unique_string_array(migrated_seen_event_ids)
		profile["run_history"] = _normalize_run_history(_ensure_array(profile.get("run_history", [])))
		profile["statistics"] = _normalize_statistics(_ensure_dict(profile.get("statistics", {})))
		var meta = _build_meta(_ensure_dict(payload.get("meta", {})), run_payload, profile, int(payload.get("updated_at_unix", 0)))
		return {
			"version": SAVE_VERSION,
			"slot_id": resolved_slot,
			"profile": profile,
			"run": run_payload,
			"meta": meta,
			"updated_at_unix": int(meta.get("updated_at_unix", payload.get("updated_at_unix", 0)))
		}
	var legacy_state = _ensure_dict(payload.get("state", {})).duplicate(true)
	legacy_state.erase("ap")
	legacy_state["run_mode"] = _normalize_run_mode(legacy_state.get("run_mode", "hard"), "hard")
	var legacy_profile = {
		"loop_index": int(payload.get("loop_index", legacy_state.get("loop_index", 1))),
		"persistent_memory_flags": _ensure_dict(payload.get("persistent_memory_flags", {})).duplicate(true),
		"tutorial_cleared": false,
		"tutorial_unlocked": false,
		"seen_endings": [],
		"seen_event_ids": _unique_string_array(_ensure_dict(legacy_state.get("seen_events", {})).keys()),
		"run_history": [],
		"statistics": _normalize_statistics({})
	}
	var legacy_meta = _build_meta({}, legacy_state, legacy_profile, int(payload.get("updated_at_unix", 0)))
	return {
		"version": SAVE_VERSION,
		"slot_id": resolved_slot,
		"profile": legacy_profile,
		"run": legacy_state,
		"meta": legacy_meta,
		"updated_at_unix": int(legacy_meta.get("updated_at_unix", payload.get("updated_at_unix", 0)))
	}

func _build_meta(existing: Dictionary, run_payload: Dictionary, profile: Dictionary, updated_at: int) -> Dictionary:
	var meta = existing.duplicate(true)
	meta["day"] = int(meta.get("day", run_payload.get("day", 1)))
	meta["phase"] = str(meta.get("phase", run_payload.get("phase", "day")))
	meta["loop_index"] = int(meta.get("loop_index", profile.get("loop_index", run_payload.get("loop_index", 1))))
	meta["run_mode"] = _normalize_run_mode(meta.get("run_mode", run_payload.get("run_mode", "hard")), "hard")
	meta["completed_loops"] = maxi(0, int(_ensure_dict(profile.get("statistics", {})).get("total_runs", meta.get("completed_loops", 0))))
	meta["display_loop"] = maxi(1, int(meta.get("completed_loops", 0)) + (0 if str(meta.get("phase", "day")) == "ended" else 1))
	meta["hp"] = int(meta.get("hp", run_payload.get("hp", 0)))
	meta["max_hp"] = int(meta.get("max_hp", run_payload.get("max_hp", 0)))
	meta["mp"] = int(meta.get("mp", run_payload.get("mp", 0)))
	meta["st"] = int(meta.get("st", run_payload.get("st", 0)))
	meta["pending_backflow_count"] = int(meta.get("pending_backflow_count", run_payload.get("pending_backflow_count", 0)))
	meta["backflow_total_count"] = int(meta.get("backflow_total_count", run_payload.get("backflow_total_count", 0)))
	meta["touch_count"] = int(meta.get("touch_count", run_payload.get("touch_count", 0)))
	meta["distortion"] = int(meta.get("distortion", run_payload.get("distortion", 0)))
	meta["final_route_id"] = str(meta.get("final_route_id", run_payload.get("final_route_id", "")))
	meta["ending_id"] = str(meta.get("ending_id", run_payload.get("ending_id", "")))
	meta["ending_title"] = str(meta.get("ending_title", run_payload.get("ending_title", "")))
	meta["active_play_seconds"] = maxf(0.0, float(meta.get("active_play_seconds", run_payload.get("active_play_seconds", 0.0))))
	meta["run_battle_count"] = maxi(0, int(meta.get("run_battle_count", run_payload.get("run_battle_count", 0))))
	meta["last_message"] = str(meta.get("last_message", run_payload.get("last_message", "")))
	meta["updated_at_unix"] = int(meta.get("updated_at_unix", updated_at))
	return meta

func _normalize_statistics(value: Dictionary) -> Dictionary:
	var result = {
		"total_runs": 0,
		"hospital_clear_count": 0,
		"true_clear_count": 0,
		"normal_clear_count": 0,
		"fiction_clear_count": 0,
		"bad_count": 0
	}
	for key in value.keys():
		result[str(key)] = int(value.get(key, 0))
	return result

func _unique_string_array(value: Array) -> Array:
	var result = []
	for item in value:
		var text = str(item)
		if text != "" and not result.has(text):
			result.append(text)
	return result

func _normalize_run_history(value: Array) -> Array:
	var result = []
	var start_index = maxi(0, value.size() - 100)
	for index in range(start_index, value.size()):
		var source = _ensure_dict(value[index])
		if source.is_empty():
			continue
		var retire_count = -1
		var retire_value = source.get("retire_count", null)
		if (typeof(retire_value) == TYPE_INT or typeof(retire_value) == TYPE_FLOAT) and float(retire_value) >= 0.0:
			retire_count = int(retire_value)
		result.append({
			"loop_index": maxi(1, int(source.get("loop_index", 1))),
			"run_mode": _normalize_run_mode(source.get("run_mode", "hard"), "hard"),
			"group": str(source.get("group", "tutorial")),
			"ending_id": str(source.get("ending_id", "")),
			"ending_title": str(source.get("ending_title", "")),
			"active_play_seconds": maxf(0.0, float(source.get("active_play_seconds", 0.0))),
			"battle_seconds": maxf(0.0, float(source.get("battle_seconds", 0.0))),
			"story_seconds": maxf(0.0, float(source.get("story_seconds", 0.0))),
			"battle_count": maxi(0, int(source.get("battle_count", 0))),
			"retire_count": retire_count,
			"battle_kinds": _ensure_dict(source.get("battle_kinds", {})).duplicate(true),
			"completed_at_unix": maxi(0, int(source.get("completed_at_unix", 0)))
		})
	return result

func _normalize_run_mode(value, fallback: String) -> String:
	var candidate = str(value).to_lower()
	if candidate == "normal" or candidate == "hard":
		return candidate
	return fallback

func _slot_path(slot_id: int = -1) -> String:
	var resolved_slot = _sanitize_slot(slot_id if slot_id > 0 else current_slot)
	return "%s/slot_%d.json" % [_save_dir, resolved_slot]

func _temp_slot_path(slot_id: int) -> String:
	return "%s.%d.%d.tmp" % [_slot_path(slot_id), Time.get_ticks_usec(), get_instance_id()]

func _backup_slot_path(slot_id: int = -1) -> String:
	return "%s.bak" % _slot_path(slot_id)

func _has_save_files(slot_id: int = -1) -> bool:
	return FileAccess.file_exists(_slot_path(slot_id)) or FileAccess.file_exists(_backup_slot_path(slot_id))

func _sanitize_slot(slot_id: int) -> int:
	return clampi(slot_id, 1, MAX_SLOT_ID)

func _ensure_save_dir() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_save_dir))

func _write_staged_save(path: String, temp_path: String, save_text: String) -> bool:
	if not _write_temp_file(temp_path, save_text):
		return false
	return _commit_temp_save(temp_path, path, save_text)

func _write_temp_file(temp_path: String, text: String) -> bool:
	var file = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_warning("Failed to open temporary save: %s" % temp_path)
		return false
	var stored = file.store_string(text)
	file.flush()
	var error = file.get_error()
	file.close()
	if not stored or error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
		push_warning("Failed to write temporary save: %s" % temp_path)
		return false
	return true

func _commit_temp_save(temp_path: String, path: String, save_text: String) -> bool:
	if FileAccess.get_file_as_string(temp_path) != save_text:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
		push_warning("Temporary save verification failed: %s" % temp_path)
		return false
	# A recovered slot may have only one usable copy, in the backup.
	if FileAccess.file_exists(path):
		var previous = FileAccess.get_file_as_string(path)
		if FileAccess.get_open_error() != OK or not _backup_previous_save(path, temp_path, previous):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
			push_warning("Failed to back up save: %s" % path)
			return false
	return _install_temp_file(temp_path, path, save_text)

func _backup_previous_save(path: String, temp_path: String, previous: String) -> bool:
	if not _is_semantically_valid_save(_parse_save_dictionary(previous)):
		return true
	var backup_temp = temp_path + ".bak.tmp"
	if not _write_temp_file(backup_temp, previous):
		return false
	if FileAccess.get_file_as_string(backup_temp) != previous:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_temp))
		return false
	return _install_temp_file(backup_temp, path + ".bak", previous)

func _install_temp_file(temp_path: String, path: String, expected: String) -> bool:
	var source = ProjectSettings.globalize_path(temp_path)
	if DirAccess.rename_absolute(source, ProjectSettings.globalize_path(path)) != OK:
		DirAccess.remove_absolute(source)
		push_warning("Failed to install save: %s" % path)
		return false
	return FileAccess.get_file_as_string(path) == expected

func _read_save_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	return _parse_save_dictionary(FileAccess.get_file_as_string(path))

func _parse_save_dictionary(text: String) -> Dictionary:
	var json = JSON.new()
	if json.parse(text) != OK:
		return {}
	var parsed = json.data
	return _ensure_dict(parsed).duplicate(true) if typeof(parsed) == TYPE_DICTIONARY else {}

func _remove_stale_temp_files(slot_id: int) -> void:
	var dir = DirAccess.open(_save_dir)
	if dir == null:
		return
	var prefix = "slot_%d.json." % _sanitize_slot(slot_id)
	var legacy_temp_name = "slot_%d.json.tmp" % _sanitize_slot(slot_id)
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if file_name == legacy_temp_name or (file_name.begins_with(prefix) and file_name.ends_with(".tmp")):
			dir.remove(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()

func _migrate_legacy_save_if_needed() -> void:
	if not FileAccess.file_exists(_legacy_save_path):
		return
	if _has_save_files(DEFAULT_SLOT):
		return
	var legacy_payload = _read_save_dictionary(_legacy_save_path)
	if not _is_semantically_valid_save(legacy_payload):
		return
	var migrated_payload = normalize_payload(legacy_payload, DEFAULT_SLOT)
	if migrated_payload.is_empty() or not _write_verified_legacy_migration(migrated_payload):
		return
	if not _is_semantically_valid_save(_read_save_dictionary(_slot_path(DEFAULT_SLOT))):
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_legacy_save_path))

func _write_verified_legacy_migration(payload: Dictionary) -> bool:
	_ensure_save_dir()
	var path = _slot_path(DEFAULT_SLOT)
	if FileAccess.file_exists(path) or FileAccess.file_exists(_backup_slot_path(DEFAULT_SLOT)):
		return false
	_remove_stale_temp_files(DEFAULT_SLOT)
	if not _write_staged_save(path, _temp_slot_path(DEFAULT_SLOT), JSON.stringify(payload)):
		return false
	if _is_semantically_valid_save(_read_save_dictionary(path)):
		return true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return false

func _is_semantically_valid_save(payload: Dictionary) -> bool:
	if payload.is_empty() or not _has_supported_version(payload):
		return false
	if payload.has("run"):
		if typeof(payload.get("run")) != TYPE_DICTIONARY or not _is_usable_run_payload(payload.get("run")):
			return false
		if payload.has("profile") and typeof(payload.get("profile")) != TYPE_DICTIONARY:
			return false
		if payload.has("meta") and typeof(payload.get("meta")) != TYPE_DICTIONARY:
			return false
		return true
	if payload.has("state"):
		return typeof(payload.get("state")) == TYPE_DICTIONARY and _is_usable_run_payload(payload.get("state"))
	return false

func _is_usable_run_payload(run_payload: Dictionary) -> bool:
	if not run_payload.has("day"):
		return false
	var day_value = run_payload.get("day")
	if typeof(day_value) != TYPE_INT and typeof(day_value) != TYPE_FLOAT:
		return false
	if day_value < 1 or day_value > RunStateClass.MAX_DAY or day_value != int(day_value):
		return false
	# Older saves without a phase resume at the day hub, as in RunState.from_dict.
	var phase = run_payload.get("phase", "day")
	return typeof(phase) == TYPE_STRING and PhaseRegistryClass.has_phase(phase)

func _has_supported_version(payload: Dictionary) -> bool:
	if not payload.has("version"):
		return true
	var version_value = payload.get("version")
	if typeof(version_value) != TYPE_INT and typeof(version_value) != TYPE_FLOAT:
		return false
	var version = int(version_value)
	return version >= 1 and version <= SAVE_VERSION and float(version) == float(version_value)

func _has_future_version(payload: Dictionary) -> bool:
	if not payload.has("version"):
		return false
	var version_value = payload.get("version")
	return (typeof(version_value) == TYPE_INT or typeof(version_value) == TYPE_FLOAT) and float(version_value) > float(SAVE_VERSION)

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []
