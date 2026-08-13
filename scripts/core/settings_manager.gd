extends RefCounted
class_name SettingsManager

const SETTINGS_PATH = "user://settings.json"
const SETTINGS_VERSION = 4
const WINDOW_SIZES = [
	"1280x720",
	"1600x900",
	"1920x1080",
	"540x960",
	"720x1280",
	"900x1600"
]
const DEFAULTS = {
	"version": SETTINGS_VERSION,
	"master_volume": 80.0,
	"bgm_volume": 70.0,
	"se_volume": 80.0,
	"fullscreen": false,
	"window_size": "1280x720",
	"animation_speed": 1.0,
	"repeat_run_assist": true,
	"text_scale": 1.0,
	"high_contrast": false,
	"reduced_motion": false
}

func load_settings() -> Dictionary:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return default_settings()
	var file = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return default_settings()
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Failed to parse settings; defaults will be used.")
		return default_settings()
	var normalized = normalize(parsed)
	if int(parsed.get("version", 0)) < SETTINGS_VERSION:
		save_settings(normalized)
	return normalized

func save_settings(value: Dictionary) -> bool:
	var file = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Failed to open settings file for write: %s" % SETTINGS_PATH)
		return false
	file.store_string(JSON.stringify(normalize(value), "  "))
	file.flush()
	return true

func default_settings() -> Dictionary:
	return DEFAULTS.duplicate(true)

func normalize(value: Dictionary) -> Dictionary:
	var result = default_settings()
	result["master_volume"] = clampf(float(value.get("master_volume", result["master_volume"])), 0.0, 100.0)
	result["bgm_volume"] = clampf(float(value.get("bgm_volume", result["bgm_volume"])), 0.0, 100.0)
	result["se_volume"] = clampf(float(value.get("se_volume", result["se_volume"])), 0.0, 100.0)
	result["fullscreen"] = bool(value.get("fullscreen", result["fullscreen"]))
	var source_version = int(value.get("version", 0))
	var window_size = str(value.get("window_size", result["window_size"]))
	# Version 1 used the old portrait default. Move existing installs to the new
	# Windows-first default once; selecting portrait again is preserved in v2.
	if source_version < 2 and window_size == "720x1280":
		window_size = "1280x720"
	result["window_size"] = window_size if WINDOW_SIZES.has(window_size) else str(result["window_size"])
	var animation_speed = float(value.get("animation_speed", result["animation_speed"]))
	result["animation_speed"] = animation_speed if [0.0, 0.75, 1.0, 1.5, 2.0].has(animation_speed) else float(result["animation_speed"])
	result["repeat_run_assist"] = bool(value.get("repeat_run_assist", result["repeat_run_assist"]))
	var text_scale = float(value.get("text_scale", result["text_scale"]))
	result["text_scale"] = text_scale if [1.0, 1.15, 1.3].has(text_scale) else float(result["text_scale"])
	result["high_contrast"] = bool(value.get("high_contrast", result["high_contrast"]))
	result["reduced_motion"] = bool(value.get("reduced_motion", result["reduced_motion"]))
	result["version"] = SETTINGS_VERSION
	return result

func apply(value: Dictionary) -> void:
	var settings = normalize(value)
	_ensure_audio_bus("BGM")
	_ensure_audio_bus("SE")
	_set_bus_volume("Master", float(settings["master_volume"]))
	_set_bus_volume("BGM", float(settings["bgm_volume"]))
	_set_bus_volume("SE", float(settings["se_volume"]))
	if DisplayServer.get_name().to_lower() == "headless":
		return
	var fullscreen = bool(settings["fullscreen"])
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	if not fullscreen:
		var size = _parse_window_size(str(settings["window_size"]))
		DisplayServer.window_set_size(size)
		_center_window(size)

func _ensure_audio_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var index = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")

func _set_bus_volume(bus_name: String, percent: float) -> void:
	var index = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	var normalized = clampf(percent / 100.0, 0.0, 1.0)
	AudioServer.set_bus_mute(index, normalized <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(normalized, 0.0001)))

func _parse_window_size(value: String) -> Vector2i:
	var parts = value.split("x", false)
	if parts.size() != 2:
		return Vector2i(1280, 720)
	return Vector2i(maxi(360, int(parts[0])), maxi(640, int(parts[1])))

func _center_window(size: Vector2i) -> void:
	var screen = DisplayServer.window_get_current_screen()
	var usable = DisplayServer.screen_get_usable_rect(screen)
	var position = usable.position + (usable.size - size) / 2
	DisplayServer.window_set_position(position)
