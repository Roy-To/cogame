extends SceneTree

const Director = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")
const SLOT = 92

var scene
var failures = []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.session_active = true
	scene.title_overlay.hide()
	scene.game_root.show()
	scene.state = State.new()
	scene.director = Director.new()
	scene.director.setup(scene.state, SLOT, false)
	scene.settings["text_scale"] = 1.3
	scene.settings["repeat_run_assist"] = false
	for bounds in [Vector2i(1280, 720), Vector2i(540, 900)]:
		root.size = bounds
		DisplayServer.window_set_size(bounds)
		await process_frame
		for phase in ["event", "memory_choice", "final_choice"]:
			await _check_story(phase)
	scene.director.delete_saved_run(SLOT)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("STORY_CONTROLS_OK")
	quit(0 if failures.is_empty() else 1)

func _check_story(phase: String) -> void:
	var state = scene.state
	var data = scene.director.data
	state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	state.day = 2
	state.phase = phase
	state.last_message = "一頁目。\n二頁目。\n三頁目。\n四頁目。"
	if phase == "event":
		state.current_event = data.get_event("ev_loop2_nap_drip").duplicate(true)
		state.current_event.text = state.last_message
	elif phase == "memory_choice":
		state.pending_memory_boss = data.boss_for_day(2)
	scene.input_mode_manager.mode = "pointer"
	scene._refresh_ui()
	await _settle()
	var before = state.to_dict()
	var rng = scene.director.rng.state
	var preview = scene.mobile_event_choice_preview
	var mobile = scene._is_portrait_mock_view() or scene._use_landscape_pixel_story()
	var buttons = scene.mobile_adv_choice_buttons if mobile else scene.action_buttons
	# Press the actual reveal button on both pages, including the last page
	# where the first button will later become a consequential choice.
	for page in range(2):
		_expect(buttons[0].is_visible_in_tree() and scene.current_actions[0].cmd == "story_reveal", "Missing reveal control")
		buttons[0].pressed.emit()
		await _settle()
		_expect(not scene.story_renderer.is_revealing(), "Reveal ignored")
		_expect(scene.event_choice_confirm_index == -1 and not preview.panel.visible, "Reveal opened a confirmation")
		if scene.story_renderer.is_revealing() or scene.event_choice_confirm_index != -1:
			return
		if page == 0:
			_expect(scene.current_actions.size() == 1 and scene.current_actions[0].cmd == "story_next", "Choices opened early")
			buttons[0].pressed.emit()
			await _settle()
	_expect(scene.story_paginator.is_last_page(), "Missing final page")
	if not mobile:
		for i in range(scene.current_actions.size()):
			var rect = buttons[i].get_global_rect()
			_expect(scene.action_scroll.get_global_rect().encloses(rect) and scene.get_viewport_rect().encloses(rect), "Story action %d clipped at %s" % [i, rect])
		_expect(state.to_dict() == before and scene.director.rng.state == rng, "Revealing a desktop page resolved a choice")
		return
	for key in [KEY_ESCAPE, JOY_BUTTON_B]:
		buttons[1].pressed.emit()
		await _settle()
		_expect(preview.panel.is_visible_in_tree() and scene.event_choice_confirm_index == 1, "Wrong confirmation")
		_expect(scene.get_viewport_rect().encloses(preview.execute_button.get_global_rect()), "Confirm action clipped")
		if scene._use_landscape_pixel_story() and key == KEY_ESCAPE:
			root.gui_release_focus()
			scene.input_mode_manager.mode = "touch"
			var pad = InputEventJoypadButton.new()
			pad.button_index = JOY_BUTTON_A
			await _press(pad)
			_expect(preview.panel.is_visible_in_tree() and preview.back_button.has_focus(), "Switching to a pad should focus reselect without confirming")
		var event
		if key == KEY_ESCAPE:
			event = InputEventKey.new()
			event.physical_keycode = KEY_ESCAPE
		else:
			event = InputEventJoypadButton.new()
			event.button_index = JOY_BUTTON_B
		await _press(event)
		_expect(not preview.panel.visible and scene.story_paginator.is_last_page(), "Cancel moved away from final page")
		_expect(buttons[1].has_focus(), "Cancel lost the selected choice")

	# Paging out and back invalidates the pending command even at the same index.
	buttons[1].pressed.emit()
	for code in [KEY_Q, KEY_E]:
		var key = InputEventKey.new()
		key.physical_keycode = code
		await _press(key)
		if code == KEY_E:
			# A held reveal press must not carry over to a replacement command.
			var pointer = InputEventMouseButton.new()
			pointer.button_index = MOUSE_BUTTON_LEFT
			pointer.position = buttons[0].get_global_rect().get_center()
			pointer.pressed = true
			root.push_input(pointer, true)
			_expect(buttons[0].button_pressed, "Pointer missed the reveal button")
			scene._advance_story_reveal(10)
			await _settle()
			pointer.pressed = false
			root.push_input(pointer, true)
			_expect(scene.event_choice_confirm_index == -1, "Release selected the new first choice")
		else:
			scene._advance_story_reveal(10)
		await _settle()
		_expect(not preview.panel.visible and scene.event_choice_confirm_index == -1, "Page change kept a stale selection")
	preview.execute_button.pressed.emit()
	_expect(scene.story_paginator.is_last_page(), "Page navigation did not return")
	if state.phase != phase or scene.current_actions.size() < 2:
		_expect(false, "Paging unexpectedly executed an action")
		return
	# A changed command must not be executed by the old confirmation button.
	buttons[1].pressed.emit()
	scene.current_actions[1] = scene.current_actions[0].duplicate(true)
	preview.execute_button.pressed.emit()
	_expect(not preview.panel.visible, "Changed choice kept a stale confirmation")
	_expect(state.to_dict() == before and scene.director.rng.state == rng, "Reading or cancelling resolved a choice")

func _press(event: InputEvent) -> void:
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event.pressed = false
	root.push_input(event, true)
	await _settle()

func _settle() -> void:
	await process_frame
	await process_frame

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append("%s (%s, %s)" % [message, scene.state.phase, root.size])
