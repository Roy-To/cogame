extends SceneTree

func _init() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	_run.call_deferred(scene)

func _run(scene) -> void:
	# Use the desktop layout for the 20pt baseline. Headless defaults to 64x64.
	root.size = Vector2i(1280, 720)
	for _frame in range(3):
		await process_frame
	if scene.se_player != null:
		scene.se_player.free()
		scene.se_player = null
	scene.settings["text_scale"] = 1.3
	scene.settings["high_contrast"] = true
	scene.settings["reduced_motion"] = true
	scene._apply_accessibility_settings()
	var title_size = scene.title_quick_config_button.get_theme_font_size("font_size")
	if title_size != 26:
		_fail("130 percent text scale did not update explicit font override: %d" % title_size)
		return
	var theme_updates = []
	var count_update = func(): theme_updates.append(true)
	scene.theme.changed.connect(count_update)
	scene.title_quick_config_button.theme_changed.connect(count_update)
	scene._apply_accessibility_settings()
	scene.theme.changed.disconnect(count_update)
	scene.title_quick_config_button.theme_changed.disconnect(count_update)
	if not theme_updates.is_empty():
		_fail("reapplying unchanged accessibility settings invalidated the UI theme")
		return
	if scene.title_quick_config_button.get_theme_font_size("font_size") != title_size:
		_fail("text scale compounded after reapplication")
		return
	# 320px wide uses a 1280-unit canvas. A 16px menu label scales to 83 units.
	for size in [Vector2i(320, 568), Vector2i(1280, 720)]:
		root.size = size
		for _frame in range(3):
			await process_frame
		var expected = 83 if size.x == 320 else 26
		if scene.title_quick_config_button.get_theme_font_size("font_size") != expected:
			_fail("text scale did not follow the title layout at %s" % size)
			return
	if scene.theme.get_constant("outline_size", "Button") < 2:
		_fail("high contrast did not enable text outline")
		return
	if scene._motion_effects_enabled() or scene._flash_effects_enabled():
		_fail("reduced motion did not suppress motion and flash effects")
		return
	scene._show_config_panel()
	if scene.config_text_scale_option.get_selected_metadata() != 1.3:
		_fail("Config did not select saved text scale")
		return
	if scene.config_high_contrast_option.get_selected_metadata() != true:
		_fail("Config did not select high contrast")
		return
	if scene.config_reduced_motion_option.get_selected_metadata() != true:
		_fail("Config did not select reduced motion")
		return
	scene.settings["text_scale"] = 1.0
	scene.settings["high_contrast"] = false
	scene.settings["reduced_motion"] = false
	scene._apply_accessibility_settings()
	if scene.title_quick_config_button.get_theme_font_size("font_size") != 20:
		_fail("default text scale did not restore base font size")
		return
	if not scene._motion_effects_enabled() or not scene._flash_effects_enabled():
		_fail("normal motion settings were not restored")
		return
	print("ACCESSIBILITY_UI_OK")
	if scene.bgm_player != null:
		scene.bgm_player.queue_free()
		scene.bgm_player = null
	scene.queue_free()
	for _frame in range(3):
		await process_frame
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
