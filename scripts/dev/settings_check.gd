extends SceneTree

const SettingsManagerClass = preload("res://scripts/core/settings_manager.gd")

func _init() -> void:
	var manager = SettingsManagerClass.new()
	var normalized = manager.normalize({
		"master_volume": 140,
		"bgm_volume": -5,
		"se_volume": 45,
		"window_size": "invalid",
		"animation_speed": 9.0
	})
	var failures = []
	if float(normalized.get("master_volume", -1)) != 100.0:
		failures.append("master volume is not clamped")
	if float(normalized.get("bgm_volume", -1)) != 0.0:
		failures.append("BGM volume is not clamped")
	if str(normalized.get("window_size", "")) != "1280x720":
		failures.append("invalid window size does not use default")
	var legacy_settings = manager.normalize({"version": 1, "window_size": "720x1280"})
	if str(legacy_settings.get("window_size", "")) != "1280x720":
		failures.append("legacy portrait default is not migrated to landscape")
	var portrait_settings = manager.normalize({"version": 2, "window_size": "720x1280"})
	if str(portrait_settings.get("window_size", "")) != "720x1280":
		failures.append("explicit portrait window size is not preserved")
	var large_landscape_settings = manager.normalize({"version": 2, "window_size": "1600x900"})
	if str(large_landscape_settings.get("window_size", "")) != "1600x900":
		failures.append("large landscape window size is not preserved")
	if float(normalized.get("animation_speed", -1)) != 1.0:
		failures.append("invalid animation speed does not use default")
	var slow_settings = manager.normalize({"animation_speed": 0.75})
	if float(slow_settings.get("animation_speed", -1)) != 0.75:
		failures.append("slow animation speed is not preserved")
	var fastest_settings = manager.normalize({"animation_speed": 2.0, "repeat_run_assist": false})
	if float(fastest_settings.get("animation_speed", -1)) != 2.0:
		failures.append("fastest animation speed is not preserved")
	if bool(fastest_settings.get("repeat_run_assist", true)):
		failures.append("repeat-run assist opt-out is not preserved")
	var accessible_settings = manager.normalize({"text_scale": 1.3, "high_contrast": true, "reduced_motion": true})
	if float(accessible_settings.get("text_scale", 0.0)) != 1.3:
		failures.append("large text scale is not preserved")
	if not bool(accessible_settings.get("high_contrast", false)):
		failures.append("high contrast is not preserved")
	if not bool(accessible_settings.get("reduced_motion", false)):
		failures.append("reduced motion is not preserved")
	var invalid_accessibility = manager.normalize({"text_scale": 9.0})
	if float(invalid_accessibility.get("text_scale", 0.0)) != 1.0:
		failures.append("invalid text scale does not use default")
	manager.apply(normalized)
	if AudioServer.get_bus_index("BGM") < 0:
		failures.append("BGM audio bus is missing")
	if AudioServer.get_bus_index("SE") < 0:
		failures.append("SE audio bus is missing")
	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		quit(1)
		return
	print("Settings checks: ok")
	quit()
