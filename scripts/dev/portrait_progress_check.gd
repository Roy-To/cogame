extends "res://scripts/dev/card_input_fixture.gd"

var scene

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Progress checks require an isolated test home")
		quit(1)
		return
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.settings.reduced_motion = true
	await _resize(Vector2i(390, 844))
	for phase in ["guide", "day", "night_map", "battle"]:
		await _check(phase)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("PORTRAIT_PROGRESS_OK")
	quit(0 if failures.is_empty() else 1)

func _check(phase: String) -> void:
	var state = scene.state
	var director = scene.director
	var data = director.data
	state.reset(data.run_config, data.starting_deck(), 1 if phase == "guide" else 2, {}, phase == "guide")
	var button: Button
	match phase:
		"guide", "day":
			state.phase = "day"
			state.day_actions_left = 2
			button = scene.tutorial_guide_button if phase == "guide" else scene.mobile_day_buttons[0]
		"night_map":
			director._open_night_map()
			button = scene.mobile_night_buttons[scene._available_route_indices()[0]]
		"battle":
			director.debug_start_encounter_template("common_full_future_five")
			button = scene.mobile_battle_end_turn_button
	scene._refresh_ui()
	await _settle()
	_expect(director.save_run(), "Could not save initial state")
	var file = director.save_manager._slot_path()
	var saved = FileAccess.get_file_as_string(file)
	var before = state.to_dict()
	var rng = director.rng.state
	for gesture in ["cancel", "swipe", "vertical", "rotate", "blur"]:
		if phase == "night_map":
			scene.game_scroll.ensure_control_visible(button)
			await _settle()
		if not button.is_visible_in_tree() or button.disabled or not scene.get_viewport_rect().has_point(button.get_global_rect().get_center()):
			failures.append("Missing %s control for %s" % [phase, gesture])
			return
		if gesture == "blur":
			var point = button.get_global_rect().get_center()
			await _touch(point, 0, true)
			await _pointer(point, true, InputEvent.DEVICE_ID_EMULATION)
			scene._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			await _touch(point, 0, false)
			await _pointer(point, false, InputEvent.DEVICE_ID_EMULATION)
			await _settle()
		else:
			await _gesture(button, gesture)
		if before != state.to_dict() or director.rng.state != rng or FileAccess.get_file_as_string(file) != saved:
			failures.append("%s committed on %s" % [phase, gesture])
			return
		if phase == "night_map":
			_expect(scene.night_preview.candidate == -1, "Canceled route left a preview after %s" % gesture)
	if phase == "night_map":
		# A 4px wobble on a phone should not start a horizontal scroll.
		var point = button.get_global_rect().get_center()
		var delta = Vector2(4 * scene.get_viewport_rect().size.x / root.size.x, 0)
		await _touch(point, 0, true)
		await _pointer(point, true, InputEvent.DEVICE_ID_EMULATION)
		var move = InputEventScreenDrag.new()
		move.position = point + delta
		move.relative = delta
		root.push_input(move, true)
		await process_frame
		await _touch(move.position, 0, false)
		await _pointer(move.position, false, InputEvent.DEVICE_ID_EMULATION)
		await _settle()
	else:
		await _gesture(button, "tap")
	match phase:
		"guide": _expect(not scene.tutorial_overlay.visible and state.tutorial_hints_seen.get("day_intro", false), "Guide did not close")
		"day": _expect(state.day_actions_left == 1, "Expected one day action")
		"night_map": _expect(state.phase != "night_map", "Slight movement canceled route selection")
		"battle": _expect(state.battle.turn == before.battle.turn + 1, "Expected exactly one turn")
	_expect(FileAccess.get_file_as_string(file) != saved, "Fresh %s tap did not save" % phase)
