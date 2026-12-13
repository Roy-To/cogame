extends "res://scripts/dev/card_input_fixture.gd"

var scene
var scroll: ScrollContainer
var save: Button
var discard: Button

func _init() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/") or FileAccess.file_exists("user://settings.json"):
		push_error("Portrait Config checks require a clean isolated home")
		quit(1)
		return
	OS.unset_environment("COGAME_AUTO_LOAD_SLOT")
	OS.unset_environment("COGAME_AUTO_PHASE")
	_run.call_deferred()

func _run() -> void:
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await _resize(Vector2i(1280, 720))
	await _gesture(scene.title_quick_config_button, "tap")
	scroll = scene.menu_navigation.config_scroll
	for button in scene.config_panel.find_children("*", "Button", true, false):
		if button.text == "保存して閉じる":
			save = button
		elif button.text == "保存せず戻る":
			discard = button
	var initial = [save.get_global_rect(), scene.config_master_slider.size, scene.config_text_scale_option.size]
	for bounds in [Vector2i(320, 480), Vector2i(320, 568), Vector2i(390, 844), Vector2i(540, 900), Vector2i(900, 1017)]:
		await _resize(bounds)
		for scale in [1.0, 1.3]:
			scene.settings.text_scale = scale
			scene._apply_accessibility_settings()
			scroll.scroll_vertical = 0
			await _settle()
			await _inspect(scale)
	scene.settings.text_scale = 1.0
	scene._apply_accessibility_settings()
	await _resize(Vector2i(1280, 720))
	scroll.scroll_vertical = 0
	await _settle()
	_expect(initial == [save.get_global_rect(), scene.config_master_slider.size, scene.config_text_scale_option.size], "Config did not restore desktop layout")
	_expect(discard != null and not discard.is_visible_in_tree(), "Unexpected desktop discard button")
	if failures.is_empty():
		await _edit()
	scene.queue_free()
	await create_timer(0.25, true, false, true).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("PORTRAIT_CONFIG_OK")
	quit(0 if failures.is_empty() else 1)

func _inspect(scale: float) -> void:
	var context = "%s x%s" % [root.size, scale]
	var pixels = float(root.size.x) / scene.get_viewport_rect().size.x
	var area = scene.config_panel.get_global_rect()
	_expect(scene.get_viewport_rect().grow(1).encloses(area), "Panel overflow at " + context)
	_expect(discard != null and discard.is_visible_in_tree(), "No touch discard at " + context)
	var bottom = scroll.get_global_rect().end.y
	var actions = []
	for control in scene.menu_navigation._controls(scene.config_panel):
		var rect = control.get_global_rect()
		_expect(minf(rect.size.x, rect.size.y) * pixels >= 43.9, "Tiny control at " + context)
		_expect(rect.position.x >= area.position.x and rect.end.x <= area.end.x, "Field overflow at " + context)
		if control is Button:
			_expect(control.get_theme_font_size("font_size") * pixels >= 12 * scale, "Tiny text at " + context)
		if control is Button and not scroll.is_ancestor_of(control):
			_expect(rect.position.y >= bottom and area.encloses(rect), "Footer clipped at " + context)
			for other in actions:
				_expect(not rect.intersects(other), "Actions overlap at " + context)
			actions.append(rect)
	_expect(actions.size() == 4, "Missing fixed actions at " + context)
	if discard == null:
		return
	_capture("top")
	var option = scene.config_text_scale_option
	scroll.ensure_control_visible(option)
	await _settle()
	if root.size.x == 390:
		await _scroll_from_option(option)
	var saved_rect = save.get_global_rect()
	await _gesture(option, "tap")
	var popup = option.get_popup()
	_expect(popup.visible, "No options at " + context)
	_expect(popup.size.x >= floori(option.size.x), "Selection list narrower than the field at " + context)
	_expect(popup.get_theme_font_size("font_size") == option.get_theme_font_size("font_size"), "Option scale mismatch at " + context)
	_expect(float(popup.size.y) * pixels >= 43.9 * option.item_count, "Option height %s at " % popup.size.y + context)
	_capture("choices")
	popup.hide()
	scroll.scroll_vertical = 100000
	await _settle()
	_expect(save.get_global_rect().is_equal_approx(saved_rect), "Footer moved at " + context)
	var trigger = scene.config_tutorial_skip_button
	var origin = trigger.get_global_rect()
	_expect(scroll.get_global_rect().grow(1).encloses(origin), "Tutorial action clipped at " + context)
	await _gesture(trigger, "tap")
	var dialog = scene.config_tutorial_skip_confirm_panel
	var ok = scene.config_tutorial_confirm_button
	_expect(dialog.is_visible_in_tree() and scene.get_viewport_rect().encloses(dialog.get_global_rect()), "Confirmation clipped at " + context)
	_expect(not origin.intersects(ok.get_global_rect()), "Double tap can start a run at " + context)
	for button in [ok, scene.config_tutorial_cancel_button]:
		_expect(button.size.y * pixels >= 43.9 and dialog.get_global_rect().encloses(button.get_global_rect()), "Small confirmation at " + context)
	_capture("dialog")
	await _gesture(scene.config_tutorial_cancel_button, "tap")
	_expect(scene.config_panel.is_visible_in_tree() and not scene.session_active, "Confirmation did not cancel")

func _scroll_from_option(option: OptionButton) -> void:
	var before = scroll.scroll_vertical
	var index = option.selected
	await _drag(option, Vector2(0, -190))
	_expect(scroll.scroll_vertical > before and not option.get_popup().visible and option.selected == index, "Swipe on a setting did not scroll safely")

func _drag(control: Control, delta: Vector2, canceled: bool = false, mouse_first: bool = false) -> void:
	var point = control.get_global_rect().get_center()
	if mouse_first:
		await _pointer(point, true, InputEvent.DEVICE_ID_EMULATION)
		await _touch(point, 0, true)
	else:
		await _touch(point, 0, true)
		await _pointer(point, true, InputEvent.DEVICE_ID_EMULATION)
	var drag = InputEventScreenDrag.new()
	drag.index = 0
	drag.position = point + delta
	root.push_input(drag, true)
	var motion = InputEventMouseMotion.new()
	motion.device = InputEvent.DEVICE_ID_EMULATION
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = drag.position
	motion.relative = delta
	root.push_input(motion, true)
	await process_frame
	if mouse_first:
		await _pointer(drag.position, false, InputEvent.DEVICE_ID_EMULATION)
		await _touch(drag.position, 0, false, canceled)
	else:
		await _touch(drag.position, 0, false, canceled)
		await _pointer(drag.position, false, InputEvent.DEVICE_ID_EMULATION)
	await _settle()

func _edit() -> void:
	await _resize(Vector2i(390, 844))
	var slider = scene.config_master_slider
	var before = slider.value
	scroll.scroll_vertical = 0
	await _settle()
	for mouse_first in [false, true]:
		await _drag(slider, Vector2(12, -190), false, mouse_first)
		_expect(slider.value == before and scroll.scroll_vertical > 0, "Vertical swipe changed volume or failed to scroll")
		scroll.scroll_vertical = 0
		await _settle()
		await _drag(slider, Vector2(-170, 0), true, mouse_first)
		_expect(slider.value == before, "Interrupted volume drag changed settings")
	await _drag(slider, Vector2(-170, 0))
	_expect(slider.value < 50 and scroll.scroll_vertical == 0, "Horizontal slider drag failed")
	slider.value = before - 10
	for action in [save, discard]:
		for kind in ["cancel", "swipe", "rotate"]:
			await _gesture(action, kind)
			_expect(scene.config_panel.is_visible_in_tree() and not FileAccess.file_exists("user://settings.json"), "Interrupted press closed or saved")
	scroll.ensure_control_visible(scene.config_tutorial_skip_button)
	await _settle()
	await _gesture(scene.config_tutorial_skip_button, "tap")
	await _gesture(scene.config_tutorial_confirm_button, "cancel")
	_expect(scene.config_tutorial_skip_confirm_panel.visible and not scene.session_active, "Canceled confirmation changed run")
	await _pad(JOY_BUTTON_B)
	_expect(slider.value == before - 10, "Canceled confirmation reset draft")
	await _gesture(discard, "tap")
	_expect(not scene.config_overlay.visible and not FileAccess.file_exists("user://settings.json"), "Discard wrote settings")
	await _gesture(scene.title_quick_config_button, "tap")
	_expect(slider.value == before, "Discard kept draft")
	for size in scene.SettingsManagerClass.WINDOW_SIZES:
		scene._select_config_option(scene.config_window_size_option, size)
		_expect(scene._config_from_controls().window_size == size, "Config changed selected window size " + size)
	scene._select_config_option(scene.config_window_size_option, "720x1280")
	scene._select_config_option(scene.config_text_scale_option, 1.3)
	await _gesture(save, "tap")
	var stored = scene.settings_manager.load_settings()
	_expect(not scene.config_overlay.visible and stored.text_scale == 1.3, "Save lost text scale")
	_expect(stored.window_size == "720x1280", "Save migrated an explicit portrait size")
	_expect(not scene.save_manager._has_save_files(1), "Changing settings wrote a run")

func _capture(label: String) -> void:
	var folder = OS.get_environment("COGAME_TITLE_QA_DIR")
	if not folder.is_empty() and root.size.x == 390:
		var name = "config-%s-%s-%s.png" % [label, OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), scene.settings.text_scale]
		_expect(root.get_texture().get_image().save_png(folder.path_join(name)) == OK, "Config capture failed")
