extends SceneTree

const Saves = preload("res://scripts/core/save_manager.gd")
var scene
var failures := []

func _init() -> void:
	# Exercise the actual quick actions only in a new QA profile.
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Menu navigation requires an isolated test home")
		quit(1)
		return
	if Saves.new()._has_save_files(Saves.DEFAULT_SLOT):
		push_error("Menu navigation requires an empty test slot")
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
	await _key(KEY_RIGHT)
	_expect(scene.title_quick_new_button.has_focus(), "No keyboard entry on fresh title")
	await _key(KEY_RIGHT)
	_expect(scene.title_quick_config_button.has_focus(), "Disabled Continue should be skipped")
	await _key(KEY_LEFT)
	await _key(KEY_ENTER)
	_expect(_inside(scene.run_mode_prompt_panel) and _label().begins_with("Normal"), "New Game should focus Normal")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_expect(_inside(scene.run_mode_prompt_panel) and _label().begins_with("Hard"), "Difficulty selection left its prompt")
	await _pad(JOY_BUTTON_B)
	_expect(not scene.run_mode_prompt_panel.visible and scene.title_quick_new_button.has_focus(), "B must cancel difficulty and restore New Game")
	_expect(not scene.save_manager._has_save_files(Saves.DEFAULT_SLOT), "Opening a menu created a save")
	if failures.is_empty():
		await _key(KEY_ENTER)
		scene.settings.text_scale = 1.3
		await _key(KEY_ENTER)
		_expect(scene.session_active and scene.state.run_mode == "normal", "Keyboard did not start the selected mode")
		if scene.session_active and not scene._use_landscape_pixel_story():
			# Wait until the initial scroll reset and layout passes are complete.
			for i in range(12):
				await process_frame
			var first = scene.action_buttons[0]
			_expect(first.has_focus() and scene.get_viewport_rect().encloses(first.get_global_rect()) and scene.action_scroll.get_global_rect().encloses(first.get_global_rect()), "Opening choice out of view")
			_expect(scene.game_scroll.get_global_rect().encloses(scene.scene_title_label.get_global_rect()), "Opening title scrolled off screen")
			_expect(not scene.desktop_event_choice_preview.panel.visible, "No preview needed for a simple continue action")
	if failures.is_empty():
		await _guide()
		scene.state.hp = 22
		scene._show_title_overlay()
		await _settle()
		var path = scene.save_manager._slot_path(Saves.DEFAULT_SLOT)
		var saved = FileAccess.get_sha256(path)
		_expect(saved.length() == 64 and scene.title_quick_continue_button.has_focus(), "Continue should be selected on return")
		await _protect_run()
		await _achievements()
		await _config()
		_expect(not scene.session_active and saved == FileAccess.get_sha256(path), "Menus replaced the saved run")
		if failures.is_empty():
			await _key(KEY_LEFT)
			await _key(KEY_ENTER)
			_expect(scene.session_active and scene.state.hp == 22, "Continue did not restore the existing run")
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("MENU_NAVIGATION_OK")
	quit(0 if failures.is_empty() else 1)

func _guide() -> void:
	await _key(KEY_ENTER)
	await _settle()
	_expect(scene.state.phase == "day", "Opening did not lead to day selection")
	for key in [KEY_TAB, KEY_LEFT, KEY_ESCAPE]:
		await _key(key)
		_expect(scene.tutorial_guide_button.has_focus() and scene.tutorial_overlay.visible, "Guide exposed the controls behind it")
	await _pad(JOY_BUTTON_A)
	_expect(not scene.tutorial_overlay.visible and scene.state.tutorial_hints_seen.get("day_intro", false), "A did not acknowledge the guide")
	if not scene._use_landscape_pixel_day():
		_expect(scene.action_buttons[0].has_focus(), "Day selection did not regain focus")
		for i in range(5):
			var button = scene.action_buttons[i]
			var rect = button.get_global_rect()
			_expect(button.is_visible_in_tree() and scene.game_scroll.get_global_rect().encloses(rect) and scene.action_scroll.get_global_rect().encloses(rect), "Day action %d out of view at %s" % [i, rect])

func _protect_run() -> void:
	await _key(KEY_LEFT)
	await _pad(JOY_BUTTON_A)
	_expect(_inside(scene.run_mode_prompt_panel) and _label() == "キャンセル", "Existing progress needs a safe default")
	_expect(not scene.title_button_row.is_visible_in_tree(), "Overlapping title buttons remain active")
	await _key(KEY_TAB)
	_expect(_inside(scene.run_mode_prompt_panel), "Tab left the difficulty prompt")
	await _click(scene.title_quick_continue_button)
	_expect(scene.run_mode_prompt_panel.visible and not scene.session_active, "Pointer started Continue behind a prompt")
	await _key(KEY_ESCAPE)
	_expect(scene.title_quick_new_button.has_focus() and not scene.run_mode_prompt_panel.visible, "Escape must return to New Game")
	scene._delete_slot(Saves.DEFAULT_SLOT)
	await _settle()
	_expect(_inside(scene.delete_confirm_panel) and _label() == "キャンセル", "Delete did not default to cancel")
	await _pad(JOY_BUTTON_B)
	_expect(not scene.delete_confirm_panel.visible and scene.pending_delete_slot == -1, "Delete cancel left a pending slot")

func _achievements() -> void:
	scene.title_achievements_button.grab_focus()
	await _pad(JOY_BUTTON_A)
	_expect(_inside(scene.achievements_overlay), "Achievements did not take focus")
	_expect(scene.achievements_panel.get_global_rect().encloses(scene.achievement_buttons[0].get_global_rect()), "First achievement off screen")
	# This sequence used to start a new run through the achievements overlay.
	for key in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_A, JOY_BUTTON_DPAD_UP]:
		await _pad(key)
		_expect(_inside(scene.achievements_overlay) and not scene.run_mode_prompt_panel.visible and not scene.session_active, "Back menu received an achievement input")
	_expect(_label() == "閉じる", "Up from first row should reach Close")
	await _pad(JOY_BUTTON_A)
	_expect(not scene.achievements_overlay.visible and scene.title_achievements_button.has_focus() and not scene.session_active, "A should close only achievements")
	await _pad(JOY_BUTTON_A)
	for i in range(scene.achievement_buttons.size() + 2):
		await _key(KEY_TAB)
		_expect(_inside(scene.achievements_overlay), "Tab escaped achievements")
	await _pad(JOY_BUTTON_B)
	_expect(not scene.achievements_overlay.visible and scene.title_achievements_button.has_focus(), "B must return to achievements entry")

func _config() -> void:
	scene.title_quick_config_button.grab_focus()
	var initial = scene.settings.duplicate(true)
	await _key(KEY_ENTER)
	_expect(scene.config_master_slider.has_focus(), "Config did not focus master volume")
	_expect(scene.config_panel.get_global_rect().encloses(scene.config_master_slider.get_global_rect()), "First setting is outside the scroll area")
	var volume = scene.config_master_slider.value
	await _key(KEY_LEFT)
	_expect(scene.config_master_slider.value < volume and scene.config_master_slider.has_focus(), "Slider did not receive Left")
	for i in range(14):
		if scene.config_tutorial_skip_button.has_focus():
			break
		await _key(KEY_DOWN)
	_expect(scene.config_tutorial_skip_button.has_focus(), "Cannot reach the tutorial setting")
	_expect(scene.config_panel.get_global_rect().encloses(scene.config_tutorial_skip_button.get_global_rect()), "Selected setting is offscreen")
	await _key(KEY_ENTER)
	_expect(scene.config_tutorial_cancel_button.has_focus(), "Tutorial replacement must start on cancel")
	for key in [KEY_TAB, KEY_DOWN, KEY_RIGHT]:
		await _key(key)
		_expect(_inside(scene.config_tutorial_skip_confirm_panel), "Input left the tutorial confirmation")
	await _pad(JOY_BUTTON_B)
	_expect(scene.config_tutorial_skip_button.has_focus() and scene.config_panel.get_global_rect().encloses(scene.config_tutorial_skip_button.get_global_rect()), "Wrong return from tutorial confirmation")
	await _key(KEY_TAB)
	await _key(KEY_TAB)
	_expect(_label() == "保存して閉じる" and scene.config_panel.get_global_rect().encloses(root.gui_get_focus_owner().get_global_rect()), "Cannot see Save and close")
	await _key(KEY_ESCAPE)
	_expect(not scene.config_overlay.visible and scene.title_quick_config_button.has_focus() and scene.settings == initial, "Escape should discard unsaved settings")
	await _key(KEY_ENTER)
	_expect(scene.config_master_slider.has_focus() and scene.config_master_slider.value == volume, "Canceled volume change persisted")
	_expect(scene.config_panel.get_global_rect().encloses(scene.config_master_slider.get_global_rect()), "First setting hidden on return")
	await _pad(JOY_BUTTON_B)
	_expect(scene.title_quick_config_button.has_focus() and not scene.config_overlay.visible, "B should close Config")

func _inside(panel: Control) -> bool:
	var focused = root.gui_get_focus_owner()
	return panel.is_visible_in_tree() and focused != null and panel.is_ancestor_of(focused)

func _label() -> String:
	var focused = root.gui_get_focus_owner()
	return focused.text if focused is Button else ""

func _key(key: Key) -> void:
	var event = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	await _press(event)

func _pad(button: JoyButton) -> void:
	var event = InputEventJoypadButton.new()
	event.button_index = button
	await _press(event)

func _click(button: Button) -> void:
	var event = InputEventMouseButton.new()
	event.position = button.get_global_rect().get_center()
	event.button_index = MOUSE_BUTTON_LEFT
	await _press(event)

func _press(event: InputEvent) -> void:
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event.pressed = false
	root.push_input(event, true)
	await _settle()

func _settle() -> void:
	for i in range(4):
		await process_frame

func _expect(ok: bool, message: String) -> void:
	if not ok and not failures.has(message):
		failures.append(message)
