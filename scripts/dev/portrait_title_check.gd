extends "res://scripts/dev/card_input_fixture.gd"

const Saves = preload("res://scripts/core/save_manager.gd")

var scene
var pixels: float
var path: String
var saved: String

func _init() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/") or Saves.new()._has_save_files(Saves.DEFAULT_SLOT):
		push_error("Portrait title checks require a fresh isolated profile")
		quit(1)
		return
	OS.unset_environment("COGAME_AUTO_LOAD_SLOT")
	OS.unset_environment("COGAME_AUTO_PHASE")
	_run.call_deferred()

func _run() -> void:
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await _settle()
	scene.settings.reduced_motion = true
	await _resize(Vector2i(390, 844))
	var new_game = scene.title_quick_new_button
	await _gesture(new_game, "tap")
	var modes = scene.menu_navigation._controls(scene.run_mode_prompt_panel)
	_expect(modes.size() == 3 and modes[0].text.begins_with("Normal"), "Fresh game did not offer both modes")
	_expect(not modes[0].get_global_rect().intersects(new_game.get_global_rect()), "Double tap starts a fresh game")
	if not failures.is_empty():
		_finish()
		return
	await _gesture(modes[0], "tap")
	_expect(scene.session_active and scene.state.run_mode == "normal", "Tap did not start a Normal run")
	if not scene.session_active:
		_finish()
		return
	scene.state.hp = 32
	scene._show_title_overlay()
	await _settle()
	path = scene.save_manager._slot_path(Saves.DEFAULT_SLOT)
	saved = FileAccess.get_sha256(path)
	_expect(saved.length() == 64, "Missing isolated save")
	await _resize(Vector2i(1280, 720))
	scene.settings.text_scale = 1.3
	scene._apply_accessibility_settings()
	await _tap(new_game)
	var desktop = modes[0].get_global_rect()
	await _key(KEY_ESCAPE)
	for size in [Vector2i(568, 270), Vector2i(667, 321), Vector2i(844, 390), Vector2i(1024, 600), Vector2i(320, 480), Vector2i(320, 568), Vector2i(390, 844), Vector2i(540, 900), Vector2i(900, 1017)]:
		await _resize(size)
		pixels = float(size.x) / scene.get_viewport_rect().size.x
		for scale in [1.0, 1.3]:
			scene.settings.text_scale = scale
			scene._apply_accessibility_settings()
			await _settle()
			await _inspect(scale)
	if failures.is_empty():
		await _resize(Vector2i(390, 844))
		await _protect(modes, desktop)
	if failures.is_empty():
		await _gesture(scene.title_quick_continue_button, "tap")
		_expect(scene.session_active and scene.state.hp == 32, "Continue lost the saved run")
	if failures.is_empty():
		await _game_controls()
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25, true, false, true).timeout
	_finish()

func _game_controls() -> void:
	for size in [Vector2i(320, 568), Vector2i(540, 900), Vector2i(900, 1017), Vector2i(390, 844)]:
		await _resize(size)
		for scale in [1.0, 1.3]:
			scene.settings.text_scale = scale
			scene._apply_accessibility_settings()
			await _settle()
			_check_portrait_header(scene)
			_capture("header")
	var phase = scene.state.phase
	var page = scene.story_paginator.page_index
	for button in [scene.deck_button, scene.header_config_button, scene.title_button]:
		for gesture in ["cancel", "swipe", "rotate"]:
			await _gesture(button, gesture)
			if not scene.session_active or scene.config_overlay.visible or scene.deck_overlay.visible:
				_expect(false, "%s opened after %s" % [button.text, gesture])
				return
		await _gesture(button, "tap")
		if button == scene.title_button:
			_expect(not scene.session_active and scene.title_overlay.visible, "Title did not save and exit")
			await _gesture(scene.title_quick_continue_button, "tap")
		else:
			var panel = scene.deck_overlay if button == scene.deck_button else scene.config_overlay
			_expect(panel.is_visible_in_tree(), "Tap did not open " + button.text)
			await _key(KEY_ESCAPE)
			_expect(not panel.visible and scene.story_paginator.page_index == page, "Menu changed the story page")
		_expect(scene.session_active and scene.state.phase == phase and scene.state.hp == 32, "Header action changed the run")
		if not failures.is_empty():
			return
		_check_portrait_header(scene)
	await _resize(Vector2i(1280, 720))
	for button in [scene.deck_button, scene.header_config_button, scene.title_button]:
		_expect(button.custom_minimum_size == Vector2.ZERO and button.get_theme_font_size("font_size") == roundi(12 * scene.settings.text_scale), "Desktop header size changed")

func _inspect(scale: float) -> void:
	var row = scene.title_button_row
	_check_options(row, 4, scale)
	_capture("title")
	var warning = scene.title_status_label
	warning.text = scene.title_slot_presenter.quick_actions({"has_newer_save": true}).notice
	warning.show()
	await _settle()
	_expect(warning.get_theme_font_size("font_size") * pixels >= 11.5 * scale, "Tiny save notice")
	_expect(scene.get_viewport_rect().encloses(warning.get_global_rect()) and not warning.get_global_rect().intersects(row.get_global_rect()), "Notice and actions overlap")
	_capture("notice")
	scene._refresh_title_overlay()
	var start = scene.title_quick_new_button.get_global_rect()
	await _tap(scene.title_quick_new_button)
	var panel = scene.run_mode_prompt_panel
	_expect(panel.is_visible_in_tree() and not row.is_visible_in_tree(), "Run modes did not replace the menu")
	_expect(scene.run_mode_prompt_label.text.contains("現在の続きは消えます"), "No overwrite warning")
	for mode in scene.menu_navigation._controls(panel):
		_expect(not mode.get_global_rect().intersects(start), "Double-tapping New Game can also hit a mode at %s x%s" % [root.size, scale])
	var edge = Vector2(start.get_center().x, start.end.y - 1)
	await _pointer(edge, true)
	await _pointer(edge, false)
	_expect(not scene.session_active and panel.visible and saved == FileAccess.get_sha256(path), "Repeated press replaced save")
	_check_options(panel, 3, scale, scene.run_mode_prompt_label)
	_capture("modes")
	await _key(KEY_ESCAPE)
	_expect(not panel.visible and saved == FileAccess.get_sha256(path), "Cancel replaced save")
	if scale == 1.3:
		scene._show_tutorial_prompt(Saves.DEFAULT_SLOT)
		await _settle()
		_check_options(scene.tutorial_prompt_panel, 2, scale, scene.tutorial_prompt_label)
		await _key(KEY_ESCAPE)
		scene._delete_slot(Saves.DEFAULT_SLOT)
		await _settle()
		_check_options(scene.delete_confirm_panel, 2, scale, scene.delete_confirm_label)
		await _pad(JOY_BUTTON_B)
		_expect(not scene.delete_confirm_panel.visible and FileAccess.get_sha256(path) == saved, "Cancel deleted save")

func _check_options(panel: Control, count: int, scale: float, label: Label = null) -> void:
	var context = "%s x%s" % [root.size, scale]
	var controls = panel.find_children("*", "Button", true, false)
	_expect(controls.size() == count and scene.get_viewport_rect().encloses(panel.get_global_rect()), "Panel outside viewport: " + context)
	var bottom = panel.global_position.y
	var right = panel.global_position.x
	if label != null:
		_expect(label.get_theme_font_size("font_size") * pixels >= 12 * scale, "Tiny prompt: " + context)
		_expect(panel.get_global_rect().encloses(label.get_global_rect()), "Prompt outside panel: " + context)
		bottom = label.get_global_rect().end.y
	for button in controls:
		var rect = button.get_global_rect()
		_expect(button.is_visible_in_tree() and panel.get_global_rect().encloses(rect) and rect.position.y >= bottom, "Invalid row: " + context)
		_expect(rect.size.y * pixels >= 43.9 and button.get_theme_font_size("font_size") * pixels >= 12 * scale, "Tiny action: " + context)
		if root.size.x > root.size.y:
			_expect(rect.position.x >= right, "Overlapping buttons: " + context)
			right = rect.end.x
		else:
			bottom = rect.end.y

func _protect(modes: Array, desktop: Rect2) -> void:
	scene.title_quick_new_button.grab_focus()
	await _pad(JOY_BUTTON_A)
	_expect(modes.back().has_focus(), "Overwrite prompt did not default to cancel")
	await _resize(Vector2i(1280, 720))
	_expect(modes.back().has_focus() and modes[0].get_global_rect().is_equal_approx(desktop), "Rotation changed selection or desktop size")
	_expect(modes[0].get_theme_font_size("font_size") == roundi(12 * 1.3), "Portrait type size persisted after rotation")
	await _resize(Vector2i(390, 844))
	for gesture in ["cancel", "swipe", "rotate"]:
		await _gesture(modes[1], gesture)
		_expect(not scene.session_active and scene.run_mode_prompt_panel.is_visible_in_tree() and saved == FileAccess.get_sha256(path), "Replaced save: " + gesture)
		if not failures.is_empty():
			return
	await _gesture(modes.back(), "tap")
	_expect(scene.title_button_row.is_visible_in_tree() and saved == FileAccess.get_sha256(path), "Touch cancel changed save")

func _capture(prefix: String) -> void:
	var folder = OS.get_environment("COGAME_TITLE_QA_DIR")
	if not folder.is_empty() and root.size in [Vector2i(568, 270), Vector2i(844, 390), Vector2i(320, 568), Vector2i(390, 844)]:
		var name = "menu-%s-%s-%d-%s.png" % [prefix, OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), root.size.x, scene.settings.text_scale]
		_expect(root.get_texture().get_image().save_png(folder.path_join(name)) == OK, "Capture failed")

func _finish() -> void:
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("PORTRAIT_TITLE_OK")
	quit(0 if failures.is_empty() else 1)
