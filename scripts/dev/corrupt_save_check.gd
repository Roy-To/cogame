extends SceneTree

const SaveManagerClass = preload("res://scripts/core/save_manager.gd")
const DEFAULT_TEST_SLOT = 96

var failures = []


func _init() -> void:
	var manager = SaveManagerClass.new()
	manager.suppress_recovery_warning = true
	var slot_id = clampi(int(OS.get_environment("COGAME_CORRUPT_SAVE_SLOT")) if OS.has_environment("COGAME_CORRUPT_SAVE_SLOT") else DEFAULT_TEST_SLOT, 1, SaveManagerClass.MAX_SLOT_ID)
	var primary_path = manager._slot_path(slot_id)
	var backup_path = manager._backup_slot_path(slot_id)
	var original_primary = _snapshot_file(primary_path)
	var original_backup = _snapshot_file(backup_path)

	manager.delete_save(slot_id)
	_write_text(primary_path, "{broken-primary")
	_write_text(backup_path, "{broken-backup")
	var corrupt_primary_before = FileAccess.get_file_as_string(primary_path)
	var corrupt_backup_before = FileAccess.get_file_as_string(backup_path)

	var summary = manager.slot_summary(slot_id)
	_expect(not bool(summary.get("has_save", true)), "a fully corrupt slot is not reported as a usable save")
	_expect(bool(summary.get("is_corrupt", false)), "a fully corrupt slot exposes its corrupt state")
	_expect(str(summary.get("label", "")) == "Corrupt", "a fully corrupt slot does not use a normal save label")
	_expect(not manager.has_save(slot_id), "has_save is false when neither primary nor backup is loadable")
	_expect(manager.load_game(slot_id).is_empty(), "loading a fully corrupt slot returns no payload")
	_expect(FileAccess.get_file_as_string(primary_path) == corrupt_primary_before, "read operations preserve the corrupt primary file")
	_expect(FileAccess.get_file_as_string(backup_path) == corrupt_backup_before, "read operations preserve the corrupt backup file")

	manager.delete_save(slot_id)
	_expect(manager.save_game({"profile": {}, "run": {"day": 2}, "meta": {}}, slot_id), "valid backup fixture first write succeeds")
	_expect(manager.save_game({"profile": {}, "run": {"day": 6}, "meta": {}}, slot_id), "valid backup fixture second write succeeds")
	_write_text(primary_path, "{broken-primary")
	_expect(manager.has_save(slot_id), "a valid backup keeps the slot loadable")
	_expect(int(manager.load_game(slot_id).get("run", {}).get("day", 0)) == 2, "a corrupt primary still recovers the valid backup")

	manager.delete_save(slot_id)
	_restore_file(primary_path, original_primary)
	_restore_file(backup_path, original_backup)

	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		quit(1)
		return
	print("Corrupt save checks: ok")
	quit()


func _snapshot_file(path: String) -> Dictionary:
	return {
		"exists": FileAccess.file_exists(path),
		"content": FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	}


func _restore_file(path: String, snapshot: Dictionary) -> void:
	if bool(snapshot.get("exists", false)):
		_write_text(path, str(snapshot.get("content", "")))
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _write_text(path: String, content: String) -> void:
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		failures.append("failed to open fixture path: %s" % path)
		return
	file.store_string(content)
	file.flush()
	file = null


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
