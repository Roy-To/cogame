extends RefCounted
class_name SaveManager

const SAVE_PATH = "user://run_save.json"

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game(payload: Dictionary) -> bool:
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Failed to open save file for write: %s" % SAVE_PATH)
		return false
	file.store_string(JSON.stringify(payload))
	return true

func load_game() -> Dictionary:
	if not has_save():
		return {}
	var text = FileAccess.get_file_as_string(SAVE_PATH)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Failed to parse save file: %s" % SAVE_PATH)
		return {}
	return parsed

func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
