extends SceneTree

const SaveManagerClass = preload("res://scripts/core/save_manager.gd")
const RunStateClass = preload("res://scripts/core/run_state.gd")

const DEFAULT_SEMANTIC_SLOT = 95
const DEFAULT_FUTURE_SLOT = 94

var failures = []
var fixture_dir = "user://save-test-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var semantic_slot = clampi(int(OS.get_environment("COGAME_SAVE_SEMANTIC_SLOT")) if OS.has_environment("COGAME_SAVE_SEMANTIC_SLOT") else DEFAULT_SEMANTIC_SLOT, 1, SaveManagerClass.MAX_SLOT_ID)
var future_slot = clampi(int(OS.get_environment("COGAME_SAVE_FUTURE_SLOT")) if OS.has_environment("COGAME_SAVE_FUTURE_SLOT") else DEFAULT_FUTURE_SLOT, 1, SaveManagerClass.MAX_SLOT_ID)


func _init() -> void:
	if DirAccess.make_dir_absolute(ProjectSettings.globalize_path(fixture_dir)) != OK:
		push_error("Failed to create isolated save fixture")
		quit(1)
		return
	_test_verified_legacy_migration()
	var manager = SaveManagerClass.new(fixture_dir, fixture_dir.path_join("run_save.json"))
	manager.suppress_recovery_warning = true
	_test_interrupted_save(manager)
	_test_semantic_primary_falls_back_to_backup(manager)
	_test_future_save_is_rejected_without_rewrite(manager)
	_test_hybrid_payload_uses_legacy_state(manager)
	_test_enemy_defeat_effect_round_trip()
	_expect(DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture_dir)) == OK, "fixture directory is clean")

	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		quit(1)
		return
	print("Save semantic hardening checks: ok")
	quit()


func _test_interrupted_save(manager) -> void:
	var path = manager._temp_slot_path(semantic_slot)
	var backup = path + ".bak"
	var staged = path + ".tmp"
	var first = JSON.stringify({"run": {"day": 1}})
	var second = JSON.stringify({"run": {"day": 2}})
	var third = JSON.stringify({"run": {"day": 3}})
	_write_text(backup, first)
	_write_text(path, second)
	_write_text(staged, third.left(5))
	_expect(not manager._commit_temp_save(staged, path, third), "a short write must fail")
	_expect(FileAccess.get_file_as_string(path) == second, "a short write must preserve the primary")
	_expect(FileAccess.get_file_as_string(backup) == first, "a short write must preserve the backup")
	_expect(not FileAccess.file_exists(staged), "a rejected temp file must be removed")

	_remove_file(backup)
	_write_text(path, second)
	_write_text(staged, third)
	var backup_dir = ProjectSettings.globalize_path(backup)
	if DirAccess.make_dir_absolute(backup_dir) == OK:
		_expect(not manager._commit_temp_save(staged, path, third), "a blocked backup path must fail")
		_expect(FileAccess.get_file_as_string(path) == second, "a failed backup must preserve the primary")
		_expect(not FileAccess.file_exists(staged), "a failed backup must clean up the staged save")
		DirAccess.remove_absolute(backup_dir)
	else:
		failures.append("could not create the backup path fixture")
	_remove_file(staged)
	_remove_file(path)


func _test_semantic_primary_falls_back_to_backup(manager) -> void:
	var primary_path = manager._slot_path(semantic_slot)
	var backup_path = manager._backup_slot_path(semantic_slot)
	var original_primary = _snapshot_file(primary_path)
	var original_backup = _snapshot_file(backup_path)
	manager.delete_save(semantic_slot)

	_expect(manager.save_game({"profile": {}, "run": {"day": 2}, "meta": {}}, semantic_slot), "semantic fallback fixture first write succeeds")
	_expect(manager.save_game({"profile": {}, "run": {"day": 6}, "meta": {}}, semantic_slot), "semantic fallback fixture second write succeeds")
	_write_text(primary_path, JSON.stringify({"foo": 1}))
	var invalid_primary = FileAccess.get_file_as_string(primary_path)
	_expect(manager.has_save(semantic_slot), "a semantic-invalid primary does not hide a valid backup")
	_expect(int(manager.load_game(semantic_slot).get("run", {}).get("day", 0)) == 2, "a semantic-invalid primary falls back to the valid backup")
	_expect(FileAccess.get_file_as_string(primary_path) == invalid_primary, "reading preserves the semantic-invalid primary")
	_expect(manager.save_game({"profile": {}, "run": {"day": 3}, "meta": {}}, semantic_slot), "saving after semantic recovery succeeds")
	_expect(int(manager.load_game(semantic_slot).get("run", {}).get("day", 0)) == 3, "saving after semantic recovery installs a valid primary")
	_expect(int(_read_json(backup_path).get("run", {}).get("day", 0)) == 2, "saving after semantic recovery preserves the last valid backup")

	manager.delete_save(semantic_slot)
	_restore_file(primary_path, original_primary)
	_restore_file(backup_path, original_backup)


func _test_future_save_is_rejected_without_rewrite(manager) -> void:
	var primary_path = manager._slot_path(future_slot)
	var backup_path = manager._backup_slot_path(future_slot)
	var original_primary = _snapshot_file(primary_path)
	var original_backup = _snapshot_file(backup_path)
	manager.delete_save(future_slot)

	_expect(manager.save_game({"profile": {}, "run": {"day": 2}, "meta": {}}, future_slot), "future-version fixture first write succeeds")
	_expect(manager.save_game({"profile": {}, "run": {"day": 6}, "meta": {}}, future_slot), "future-version fixture second write succeeds")
	var future_text = JSON.stringify({
		"version": SaveManagerClass.SAVE_VERSION + 1,
		"profile": {},
		"run": {"day": 7},
		"meta": {}
	})
	_write_text(primary_path, future_text)
	var backup_before = FileAccess.get_file_as_string(backup_path)
	_expect(manager.has_save(future_slot), "a valid backup remains available beside a future primary")
	_expect(int(manager.load_game(future_slot).get("run", {}).get("day", 0)) == 2, "a future primary falls back to a supported backup")
	_expect(not manager.save_game({"profile": {}, "run": {"day": 4}, "meta": {}}, future_slot), "autosave refuses to overwrite a future primary")
	_expect(FileAccess.get_file_as_string(primary_path) == future_text, "future primary remains byte-for-byte unchanged")
	_expect(FileAccess.get_file_as_string(backup_path) == backup_before, "future-version rejection preserves the backup")

	_write_text(primary_path, backup_before)
	_write_text(backup_path, future_text)
	_expect(not manager.save_game({"profile": {}, "run": {"day": 4}, "meta": {}}, future_slot), "autosave refuses to overwrite a future backup")
	_expect(FileAccess.get_file_as_string(primary_path) == backup_before, "future backup rejection preserves the supported primary")
	_expect(FileAccess.get_file_as_string(backup_path) == future_text, "future backup remains byte-for-byte unchanged")

	manager.delete_save(future_slot)
	_restore_file(primary_path, original_primary)
	_restore_file(backup_path, original_backup)


func _test_hybrid_payload_uses_legacy_state(manager) -> void:
	var normalized = manager.normalize_payload({
		"version": 5,
		"state": {"day": 6, "phase": "night_map", "hp": 12, "deck": [{"id": "atk_strike"}]},
		"meta": {"day": 1}
	}, semantic_slot)
	_expect(int(normalized.get("run", {}).get("day", 0)) == 6, "state/meta hybrid migrates the legacy state instead of an empty run")
	_expect(int(normalized.get("run", {}).get("hp", 0)) == 12, "state/meta hybrid preserves legacy run values")
	_expect(str(normalized.get("meta", {}).get("phase", "")) == "night_map", "state/meta hybrid rebuilds summary metadata from the legacy state")


func _test_enemy_defeat_effect_round_trip() -> void:
	var state = RunStateClass.new()
	state.enemy_defeat_effect_serial = 9
	state.last_enemy_defeat_effect = {"enemy_id": "enemy_test", "damage": 14}
	state.pending_enemy_defeat_effects = [{"serial": 8}, {"serial": 9}]
	var restored = RunStateClass.new()
	restored.from_dict(state.to_dict())
	_expect(restored.enemy_defeat_effect_serial == 9, "enemy defeat effect serial survives a run-state round trip")
	_expect(restored.last_enemy_defeat_effect == state.last_enemy_defeat_effect, "last enemy defeat effect survives a run-state round trip")
	_expect(restored.pending_enemy_defeat_effects == state.pending_enemy_defeat_effects, "pending enemy defeat effects survive a run-state round trip")


func _test_verified_legacy_migration() -> void:
	var primary_path = fixture_dir.path_join("slot_1.json")
	var backup_path = "%s.bak" % primary_path
	var legacy_path = fixture_dir.path_join("run_save.json")
	var original_primary = _snapshot_file(primary_path)
	var original_backup = _snapshot_file(backup_path)
	var original_legacy = _snapshot_file(legacy_path)
	_remove_file(primary_path)
	_remove_file(backup_path)
	_remove_file(legacy_path)
	_write_text(legacy_path, JSON.stringify({
		"version": 5,
		"state": {"day": 4, "phase": "night_map", "hp": 31},
		"meta": {"day": 1}
	}))

	var manager = SaveManagerClass.new(fixture_dir, fixture_dir.path_join("run_save.json"))
	_expect(not FileAccess.file_exists(legacy_path), "verified legacy migration removes the source only after success")
	_expect(FileAccess.file_exists(primary_path), "verified legacy migration creates the current slot")
	var migrated = manager.load_game(1)
	_expect(int(migrated.get("version", 0)) == SaveManagerClass.SAVE_VERSION, "legacy migration writes the current save version")
	_expect(int(migrated.get("run", {}).get("day", 0)) == 4, "legacy migration preserves the legacy run state")

	_remove_file(primary_path)
	_write_text(legacy_path, JSON.stringify({"foo": 1}))
	var invalid_legacy_text = FileAccess.get_file_as_string(legacy_path)
	SaveManagerClass.new(fixture_dir, fixture_dir.path_join("run_save.json"))
	_expect(not FileAccess.file_exists(primary_path), "invalid legacy data does not create a current save")
	_expect(FileAccess.get_file_as_string(legacy_path) == invalid_legacy_text, "failed legacy validation preserves the source byte-for-byte")

	_remove_file(primary_path)
	_remove_file(backup_path)
	_remove_file(legacy_path)
	_restore_file(primary_path, original_primary)
	_restore_file(backup_path, original_backup)
	_restore_file(legacy_path, original_legacy)


func _snapshot_file(path: String) -> Dictionary:
	return {
		"exists": FileAccess.file_exists(path),
		"content": FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	}


func _restore_file(path: String, snapshot: Dictionary) -> void:
	if bool(snapshot.get("exists", false)):
		_write_text(path, str(snapshot.get("content", "")))
	else:
		_remove_file(path)


func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _write_text(path: String, content: String) -> void:
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		failures.append("failed to open fixture path: %s" % path)
		return
	file.store_string(content)
	file.flush()
	file = null


func _read_json(path: String) -> Dictionary:
	var value = JSON.parse_string(FileAccess.get_file_as_string(path))
	return value if typeof(value) == TYPE_DICTIONARY else {}


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
