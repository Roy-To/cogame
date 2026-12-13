extends SceneTree

var failures := []

func _init() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Night map continuation requires an isolated test home")
		quit(1)
		return
	_run.call_deferred()

func _run() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var preview = scene.get("night_preview")
	if preview == null:
		push_error("Missing night route preview")
		quit(1)
		return
	var nodes = [{"next":[2, 3]}, {"next":[4]}, {"next":[5]}, {"next":[5]}, {"next":[5]}, {"next":[]}]
	_expect(preview.trace(nodes, 0).size() == 4 and not preview.trace(nodes, 0).has(4), "Merge cannot open the adjacent branch")
	_expect(preview.trace(nodes, 1).has(5) and preview.trace(nodes, 5).size() == 1, "Reachable terminal")
	_expect(preview.trace(nodes, -1).is_empty(), "Invalid candidate")
	scene.tutorial_overlay.hide()
	for bounds in [Vector2i(1280, 720), Vector2i(540, 900)]:
		root.size = bounds
		DisplayServer.window_set_size(bounds)
		await process_frame
		scene._refresh_ui()
		for i in range(4):
			await process_frame
		var available = scene._available_route_indices()
		var index = int(available[0])
		var mobile = scene.mobile_night_panel.is_visible_in_tree()
		var button = scene.mobile_night_buttons[index] if mobile else scene.action_buttons[0]
		var before = scene.state.to_dict()
		var rng = scene.director.rng.state
		button.mouse_entered.emit()
		_expect(preview.candidate == index, "Hover did not preview this node")
		_expect(preview.reachable.size() > 1, "No onward route highlighted")
		if available.size() > 1:
			_expect(not preview.reachable.has(int(available[1])), "Other candidate should not be reachable")
		if mobile:
			var marked = 0
			for line in scene.mobile_night_lines:
				if line.visible and line.default_color == preview.NEXT_COLOR:
					marked += 1
			_expect(marked == scene.state.night_nodes[index].next.size(), "Wrong number of next paths")
		else:
			_expect(scene.action_hint_label.text.contains("次"), "Desktop summary missing")
		_expect(before == scene.state.to_dict() and rng == scene.director.rng.state, "Preview affected run or RNG")
		await process_frame
		await process_frame
		if OS.has_environment("COGAME_ROUTE_QA_DIR"):
			var filename = "route-%s-%d.png" % [OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), bounds.x]
			var path = OS.get_environment("COGAME_ROUTE_QA_DIR").path_join(filename)
			_expect(root.get_texture().get_image().save_png(path) == OK, "Could not capture route preview")
		if available.size() > 1:
			var other = scene.mobile_night_buttons[int(available[1])] if mobile else scene.action_buttons[1]
			other.mouse_entered.emit()
			button.mouse_exited.emit()
			_expect(preview.candidate == int(available[1]) and not preview.reachable.has(index), "Late exit from previous node overwrote hovered candidate")
			other.mouse_exited.emit()
		button.mouse_exited.emit()
		_expect(preview.candidate == -1, "Pointer leave must reset the preview")
		scene.input_mode_manager.mode = "keyboard"
		button.grab_focus()
		_expect(preview.candidate == index, "Focus did not preview this node")
		if not mobile:
			_expect(scene.action_hint_label.text.contains("Enter"), "Keyboard prompt lost")
		if bounds.x > bounds.y and available.size() > 1:
			var alternative = scene.mobile_night_buttons[int(available[1])] if mobile else scene.action_buttons[1]
			alternative.grab_focus()
			await _resize(Vector2i(900, 1017))
			_expect(scene.mobile_night_buttons[int(available[1])].has_focus(), "Rotation lost the second route candidate")
			await _resize(bounds)
			_expect(alternative.has_focus() and preview.candidate == int(available[1]), "Landscape restored a different candidate")
		root.gui_release_focus()
		_expect(preview.candidate == -1, "Focus exit must restore the map")
		scene.input_mode_manager.mode = "touch"
		if mobile:
			button.button_down.emit()
			_expect(preview.candidate == index, "Touch press did not preview")
			var start = InputEventScreenTouch.new()
			start.pressed = true
			start.position = Vector2(160,80)
			scene._on_mobile_night_scroll_gui_input(start)
			var drag = InputEventScreenDrag.new()
			drag.position = Vector2(70,80)
			scene._on_mobile_night_scroll_gui_input(drag)
			_expect(preview.candidate == -1, "Scroll drag must cancel preview")
			start.pressed = false
			scene._on_mobile_night_scroll_gui_input(start)
			scene._on_mobile_night_node_pressed(index)
			_expect(scene.state.phase == "night_map", "Dragging selected a route")
		scene.input_mode_manager.mode = "pointer"
		button.mouse_entered.emit()
		if bounds.x > bounds.y:
			root.size = Vector2i(540, 900)
			DisplayServer.window_set_size(root.size)
			await process_frame
			await process_frame
			_expect(preview.candidate == -1, "Resize retained old preview")
		else:
			scene.state.night_nodes = []
			scene.state.phase = "day"
			scene._refresh_ui()
			_expect(preview.candidate == -1 and not preview.portrait_hint.visible and scene.action_hint_label.text == scene._action_hint(), "Preview leaked into another phase")
	await _check_return(scene)
	await _check_deep_map(scene)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("NIGHT_ROUTE_PREVIEW_OK")
	quit(0 if failures.is_empty() else 1)

func _check_return(scene) -> void:
	var game = scene.director
	scene.settings.reduced_motion = true
	scene.settings.text_scale = 1.3
	scene._apply_accessibility_settings()
	scene.state.reset(game.data.run_config, game.data.starting_deck(), 1, {}, true)
	scene.state.tutorial_hints_seen = {"day_intro": true, "night_map": true, "battle_basic": true}
	game._open_night_map()
	await _resize(Vector2i(900, 1017))
	scene._refresh_ui()
	var slot = scene.selected_slot
	scene._show_title_overlay()
	scene._start_slot(slot, true)
	await _settle()
	_expect(scene.state.phase == "night_map" and not scene.tutorial_overlay.visible, "Expected a resumed map with no guide")
	var first = scene.mobile_night_buttons[scene.state.night_frontier.front()]
	_expect(_visible(scene, first), "Continue hid the available night node")
	var before = scene.state.to_dict()
	var rng = scene.director.rng.state
	await _check_portrait_input(scene, first)
	if scene.state.phase != "night_map":
		return
	await _check_landscape_input(scene, first)
	if scene.state.phase != "night_map":
		return
	_expect(before.night_nodes == scene.state.night_nodes and before.night_frontier == scene.state.night_frontier and rng == scene.director.rng.state, "Inspecting the map changed the route or RNG")
	await _check_reward_return(scene, first)

func _check_portrait_input(scene, first: Button) -> void:
	scene.game_scroll.scroll_vertical = 0
	await _settle()
	_expect(scene.game_scroll.scroll_vertical == 0, "Map kept recentering after manual scroll")
	var wheel = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.position = scene.game_scroll.get_global_rect().get_center()
	wheel.pressed = true
	root.push_input(wheel, true)
	wheel.pressed = false
	root.push_input(wheel, true)
	await process_frame
	_expect(scene.game_scroll.scroll_vertical > 0, "Portrait map consumed the wheel as horizontal scrolling")
	scene.game_scroll.scroll_vertical = 0
	scene.input_mode_manager.mode = "keyboard"
	first.grab_focus()
	await _settle()
	_expect(first.has_focus() and _visible(scene, first), "Keyboard can enter an off-screen node")
	_check_hint(scene, first)
	var enter = InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	var pad = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	var keypad = InputEventKey.new()
	keypad.keycode = KEY_KP_ENTER
	keypad.physical_keycode = KEY_KP_ENTER
	for event in [enter, pad, keypad]:
		scene.game_scroll.scroll_vertical = 0
		await _settle()
		_expect(first.has_focus() and not _visible(scene, first), "Need a focused node outside the map")
		await _press(event)
		_expect(scene.state.phase == "night_map" and _visible(scene, first), "Reveal the hidden node before entering it with %s" % event.as_text())
		if scene.state.phase != "night_map":
			return

func _check_landscape_input(scene, first: Button) -> void:
	await _resize(Vector2i(1280, 720))
	var pixel = scene.mobile_night_panel.is_visible_in_tree()
	var selected = first if pixel else scene.action_buttons[0]
	_expect(selected.has_focus(), "Landscape lost keyboard focus")
	selected.grab_focus()
	await _settle()
	if pixel:
		scene.mobile_night_scroll.scroll_horizontal = 10000
	else:
		scene.game_scroll.scroll_vertical = 0
	await _settle()
	var scroll = scene.mobile_night_scroll if pixel else scene.game_scroll
	_expect(not scroll.get_global_rect().encloses(selected.get_global_rect()), "Need an off-screen landscape node")
	var pad = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	await _press(pad)
	_expect(scene.state.phase == "night_map" and scroll.get_global_rect().encloses(selected.get_global_rect()), "Pad should reveal the landscape node first")
	if scene.state.phase != "night_map":
		return
	await _resize(Vector2i(900, 1017))
	_expect(first.has_focus() and _visible(scene, first), "Rotation hid the playable node")
	root.gui_release_focus()
	scene.input_mode_manager.mode = "pointer"

func _check_reward_return(scene, first: Button) -> void:
	scene.director.enter_night_node(scene.state.night_frontier.front())
	scene.director.debug_win_battle()
	scene._refresh_ui()
	await _settle()
	scene.director.skip_card_reward()
	scene._refresh_ui()
	await _settle()
	var second = scene.mobile_night_buttons[scene.state.night_frontier.front()]
	_expect(second != first and _visible(scene, second), "Returning from the reward hid the next encounter")
	second.mouse_entered.emit()
	await _settle()
	_check_hint(scene, second)
	if OS.has_environment("COGAME_ROUTE_QA_DIR"):
		var path = OS.get_environment("COGAME_ROUTE_QA_DIR").path_join("return-%s.png" % OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"))
		_expect(root.get_texture().get_image().save_png(path) == OK, "Could not capture the return to the map")
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = second.get_global_rect().get_center()
	await _press(click)
	_expect(scene.state.phase == "battle" and scene.state.battle.get("tutorial_step") == 2, "Could not click into the second tutorial battle")

func _check_deep_map(scene) -> void:
	var game = scene.director
	scene.tutorial_overlay.hide()
	scene.state.reset(game.data.run_config, game.data.starting_deck(), 2, {}, false, "hard")
	scene.state.day = 7
	game._open_night_map()
	scene._refresh_ui()
	await _settle()
	var button = scene.mobile_night_buttons[scene.state.night_frontier.front()]
	button.mouse_entered.emit()
	await _settle()
	_check_hint(scene, button)
	for other in scene.mobile_night_buttons:
		if other.is_visible_in_tree() and other != button:
			_expect(not other.get_global_rect().intersects(scene.night_preview.portrait_hint.get_global_rect()), "The route summary covers another night node")

func _check_hint(scene, button: Button) -> void:
	var hint = scene.night_preview.portrait_hint
	var area = scene.game_scroll.get_global_rect().intersection(scene.get_viewport_rect())
	_expect(hint.is_visible_in_tree() and area.encloses(hint.get_global_rect()), "The route summary is off-screen for node %s" % button.get_meta("route_index"))
	_expect(not button.get_global_rect().intersects(hint.get_global_rect()), "The route summary covers the selected node")

func _press(event: InputEvent) -> void:
	for pressed in [true, false]:
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame
	await _settle()

func _visible(scene, button: Button) -> bool:
	return button.is_visible_in_tree() and not button.disabled and scene.game_scroll.get_global_rect().intersection(scene.get_viewport_rect()).encloses(button.get_global_rect())

func _resize(bounds: Vector2i) -> void:
	root.size = bounds
	DisplayServer.window_set_size(bounds)
	await _settle()

func _settle() -> void:
	for frame in range(10):
		await process_frame

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
