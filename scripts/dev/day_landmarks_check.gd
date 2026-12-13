extends SceneTree

const RunDirector = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")

var failures: Array[String] = []

func _init() -> void:
	OS.set_environment("COGAME_PIXEL_ART_PROTOTYPE", "1")
	_run.call_deferred()

func _run() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	scene.session_active = true
	scene.title_overlay.visible = false
	scene.game_root.visible = true
	scene.state = State.new()
	scene.director = RunDirector.new()
	scene.director.setup(scene.state, 93, false)
	for tutorial in [true, false]:
		scene.state.reset(scene.director.data.run_config, scene.director.data.starting_deck(), 1 if tutorial else 2, {}, tutorial)
		scene.state.phase = "day"
		scene._refresh_ui()
		await process_frame
		await process_frame
		# Exercise the map underneath the first-day tutorial, without saving.
		scene._hide_tutorial_overlay()
		var map = scene.mobile_day_home_map_rect if tutorial else scene.mobile_day_map_rect
		_expect(map.is_visible_in_tree(), "Expected the active map to be visible")
		_expect(scene.mobile_day_message_text.text.contains("場所"), "Day 1 needs location guidance")
		var rectangles = []
		for i in range(5):
			var button = scene.mobile_day_buttons[i]
			var rect = button.get_global_rect()
			_expect(button.is_visible_in_tree() and not button.text.is_empty(), "Missing day action")
			_expect(button.get_theme_color("font_disabled_color" if button.disabled else "font_color").a > 0.5, "Invisible landmark")
			_expect(map.get_global_rect().encloses(rect), "Action outside map")
			_expect(rect.size.x >= 44 and rect.size.y >= 44, "Small touch target")
			for previous in rectangles:
				_expect(not rect.intersects(previous), "Day actions overlap")
			var motion = InputEventMouseMotion.new()
			motion.position = rect.get_center()
			motion.global_position = motion.position
			root.push_input(motion, true)
			_expect(root.gui_get_hovered_control() == button, "Pointer missed landmark %d" % i)
			rectangles.append(rect)
			_expect(button.disabled == (tutorial and i >= 3), "Unexpected day lock")
		var first = scene.mobile_day_buttons[0]
		root.gui_release_focus()
		var dpad = InputEventJoypadButton.new()
		dpad.button_index = JOY_BUTTON_DPAD_DOWN
		dpad.pressed = true
		scene._input(dpad)
		scene._ensure_phase_focus()
		_expect(first.has_focus() and first.get_theme_color("font_focus_color").a > 0.5, "Focus must remain legible")
		scene.state.day_actions_used = ["walk"]
		scene.state.day_actions_left = 1
		scene._refresh_ui()
		_expect(first.disabled and first.text.contains("済"), "Completed location must be marked")
		scene.mobile_day_panel.visible = false
		map.visible = false
		scene._notification(Control.NOTIFICATION_RESIZED)
		await process_frame
		_expect(map.visible, "Day panel must render when restored by resize")
	scene.session_active = false
	scene.queue_free()
	await process_frame
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("DAY_LANDMARKS_OK")
	quit(0 if failures.is_empty() else 1)

func _expect(valid: bool, message: String) -> void:
	if not valid and not failures.has(message):
		failures.append(message)
