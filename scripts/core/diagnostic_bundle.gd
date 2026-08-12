extends RefCounted
class_name DiagnosticBundle

const FORMAT_VERSION = 1
const OUTPUT_DIR = "user://diagnostics"

static func default_output_path() -> String:
	var stamp = Time.get_datetime_string_from_system(true, true).replace("-", "").replace(":", "").replace("T", "-").replace(" ", "-")
	return "%s/cogame-diagnostic-%s-%03d.zip" % [OUTPUT_DIR, stamp, Time.get_ticks_msec() % 1000]

static func export_zip(path: String, state, director, settings: Dictionary, recorder, runtime_metrics: Dictionary) -> Dictionary:
	var absolute_dir = ProjectSettings.globalize_path(path.get_base_dir())
	var dir_error = DirAccess.make_dir_recursive_absolute(absolute_dir)
	if dir_error != OK and not DirAccess.dir_exists_absolute(absolute_dir):
		return {"ok": false, "error": "diagnostic_directory_unavailable"}
	var documents = _documents(state, director, settings, recorder, runtime_metrics)
	var packer = ZIPPacker.new()
	var open_error = packer.open(path)
	if open_error != OK:
		return {"ok": false, "error": "diagnostic_zip_open_failed"}
	for file_name in documents:
		var start_error = packer.start_file(str(file_name))
		if start_error != OK:
			packer.close()
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			return {"ok": false, "error": "diagnostic_zip_entry_failed"}
		var bytes = JSON.stringify(documents[file_name], "  ").to_utf8_buffer()
		if packer.write_file(bytes) != OK:
			packer.close_file()
			packer.close()
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			return {"ok": false, "error": "diagnostic_zip_write_failed"}
		packer.close_file()
	packer.close()
	return {"ok": true, "path": path, "absolute_path": ProjectSettings.globalize_path(path)}

static func _documents(state, director, settings: Dictionary, recorder, runtime_metrics: Dictionary) -> Dictionary:
	var version_info = Engine.get_version_info()
	var manifest = {
		"format_version": FORMAT_VERSION,
		"created_utc": Time.get_datetime_string_from_system(true, true),
		"application": str(ProjectSettings.get_setting("application/config/name", "CoGame")),
		"application_version": str(ProjectSettings.get_setting("application/config/version", "unversioned")),
		"godot_version": str(version_info.get("string", Engine.get_version_info().get("major", "unknown"))),
		"platform": OS.get_name(),
		"display_driver": DisplayServer.get_name(),
		"rendering_method": RenderingServer.get_current_rendering_method(),
		"settings": _safe_settings(settings),
		"privacy": "No save files, story text, screenshots, device identifiers, usernames, or home paths are included."
	}
	var summary = _run_summary(state, director)
	return {
		"manifest.json": manifest,
		"runtime_metrics.json": runtime_metrics.duplicate(true),
		"run_summary.json": summary,
		"action_trace.json": {"format_version": FORMAT_VERSION, "actions": recorder.actions() if recorder != null else []},
		"warnings.json": {"warnings": recorder.warnings() if recorder != null else []}
	}

static func _run_summary(state, director) -> Dictionary:
	if state == null:
		return {"active": false}
	var battle = state.battle if typeof(state.battle) == TYPE_DICTIONARY else {}
	return {
		"active": true,
		"phase": str(state.phase),
		"day": int(state.day),
		"loop_index": int(state.loop_index),
		"run_mode": str(state.run_mode),
		"hp": int(state.hp),
		"max_hp": int(state.max_hp),
		"mp": int(state.mp),
		"energy": int(state.energy),
		"distortion": int(state.distortion),
		"backflow": int(state.st),
		"deck_count": state.deck.size(),
		"relic_count": state.relics.size(),
		"route_node_count": state.night_nodes.size(),
		"battle_enemy_count": _array(battle.get("enemies", [])).size(),
		"battle_hand_count": _array(battle.get("hand", [])).size(),
		"battle_turn": int(battle.get("turn", 0)),
		"ending_id": str(state.ending_id),
		"rng_state": str(director.rng.state) if director != null and director.get("rng") != null else "unavailable"
	}

static func _safe_settings(settings: Dictionary) -> Dictionary:
	var result = {}
	for key in ["master_volume", "bgm_volume", "se_volume", "animation_speed", "display_mode", "window_size", "repeat_run_assist"]:
		if settings.has(key) and typeof(settings[key]) in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING]:
			result[key] = settings[key]
	return result

static func _array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []
