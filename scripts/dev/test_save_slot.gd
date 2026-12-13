extends RefCounted

const Saves = preload("res://scripts/core/save_manager.gd")

# Reject unsafe overrides before creating a manager or loading the main scene.
static func valid_override(variable: String, first_offset: int = 0, last_offset: int = 0) -> bool:
	if not OS.has_environment(variable):
		return true
	var raw = OS.get_environment(variable)
	if raw.is_valid_int() and int(raw) > Saves.SLOT_COUNT - first_offset and int(raw) <= Saves.MAX_SLOT_ID - last_offset:
		return true
	push_error("%s requires a non-player save slot" % variable)
	return false
