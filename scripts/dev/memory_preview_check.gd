extends SceneTree

const Director = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")

var failures = []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.session_active = true
	scene.title_overlay.hide()
	scene.game_root.show()
	scene.state = State.new()
	scene.director = Director.new()
	scene.director.setup(scene.state, 94, false)
	var state = scene.state
	var data = scene.director.data
	state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	state.phase = "memory_choice"
	state.day = 2
	state.pending_memory_boss = data.boss_for_day(state.day)
	state.mp = 20
	state.st = 55
	state.backflow_total_count = 14
	state.pending_backflow_count = 2
	scene.settings["text_scale"] = 1.3
	scene._refresh_ui()
	for _step in range(10):
		if scene.current_actions[0].cmd not in ["story_reveal", "story_next"]:
			break
		scene._on_action_pressed(0)
	if scene.current_actions.size() < 3 or scene.current_actions[0].cmd != "memory":
		push_error("Memory choices missing after story reveal")
		quit(1)
		return
	var before = state.to_dict()
	var rng = scene.director.rng.state
	for bounds in [Vector2i(1280, 720), Vector2i(540, 900)]:
		root.size = bounds
		DisplayServer.window_set_size(bounds)
		await process_frame
		scene._refresh_ui()
		await process_frame
		await process_frame
		var mobile = scene._is_portrait_mock_view() or scene._use_landscape_pixel_story()
		var buttons = scene.mobile_adv_choice_buttons if mobile else scene.action_buttons
		for i in range(3):
			var label = buttons[i].text
			_expect(buttons[i].is_visible_in_tree(), "Memory choice hidden")
			_expect(label.contains(["MP 20→25", "MP 20→35", "MP 20→30"][i]), "Wrong MP for %d" % i)
			_expect(label.contains(["逆流値 55→35", "逆流値 55→0", "逆流値 55→70"][i]), "Wrong backflow value for %d" % i)
			_expect(label.contains("注意→危険") == (i == 1) and label.contains("予約 +1回") == (i == 1), "Wrong risk or reservation for %d" % i)
			_expect(not label.contains("歪み") and not label.contains("distortion"), "Hidden value in memory label")
		_capture("memory", bounds.x)
		if not mobile:
			scene.input_mode_manager.mode = "keyboard"
			buttons[1].grab_focus()
			await process_frame
			await process_frame
			var preview = scene.desktop_event_choice_preview
			_expect(preview.panel.is_visible_in_tree() and preview.card_center.is_visible_in_tree(), "Memory card missing for focused choice")
			_expect(preview.effect_label.text.contains(scene._memory_touch_card_name()) and preview.effect_label.text.contains("呪い 1枚"), "Missing card or curse in memory preview")
			_expect(scene.get_viewport_rect().encloses(preview.panel.get_global_rect()) and not preview.panel.get_global_rect().intersects(scene.action_scroll.get_global_rect()), "Memory preview clipped or covering choices")
			_capture("memory-focus", bounds.x)
			root.gui_release_focus()
			scene.input_mode_manager.mode = "pointer"
			_expect(not preview.panel.visible and scene.event_choice_confirm_index == -1, "Desktop preview left a confirmation behind")
		if mobile:
			scene.input_mode_manager.mode = "keyboard"
			buttons[1].pressed.emit()
			await process_frame
			await process_frame
			var preview = scene.mobile_event_choice_preview
			_expect(preview.panel.is_visible_in_tree() and preview.effect_label.text.contains("注意→危険"), "Missing confirmation forecast")
			_expect(preview.effect_label.text.contains("呪い 1枚"), "Missing curse in mobile memory preview")
			_expect(scene.get_viewport_rect().encloses(preview.panel.get_global_rect()), "Memory confirmation extends off screen at %s" % bounds)
			_expect(preview.card_center.is_visible_in_tree(), "Touch card missing")
			if scene._use_landscape_pixel_story():
				_expect(preview.back_button.has_focus(), "Memory confirmation lost focus")
			_capture("memory-confirm", bounds.x)
			preview.back_button.pressed.emit()
			scene.input_mode_manager.mode = "pointer"
			await process_frame
			for i in range(3):
				_expect(buttons[i].is_visible_in_tree(), "Memory choice missing after cancellation")
			_expect(scene.event_choice_confirm_index == -1, "Memory cancellation failed")
	_expect(state.to_dict() == before and scene.director.rng.state == rng, "Preview mutated the run")
	state.st = 10
	_expect(scene._memory_action_label("seal").contains("逆流値 10→0"), "Seal below zero")
	state.st = 54
	_expect(not scene._memory_action_label("touch").contains("予約"), "Early reservation")
	state.st = 55
	state.backflow_total_count = 24
	_expect(scene._memory_action_label("touch").contains("危険→臨界"), "Critical boundary missing")
	state.backflow_total_count = 14
	state.tutorial_mode = true
	_expect(not scene._memory_action_label("touch").contains("危険度"), "Tutorial reveals risk")
	state.tutorial_mode = false
	scene.mobile_adv_choice_buttons[1].pressed.emit()
	scene.mobile_event_choice_preview.execute_button.pressed.emit()
	_expect(state.mp == 35 and state.st == 0 and state.backflow_total_count == 15 and state.pending_backflow_count == 3, "Forecast disagrees with resolution")
	scene.session_active = false
	scene.queue_free()
	# Confirm, memory and MP sounds start on the last frame. The audio thread
	# releases them in real time after the scene exits, independent of game time.
	await scene.tree_exited
	await process_frame
	await create_timer(0.25, true, false, true).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("MEMORY_PREVIEW_OK")
	quit(0 if failures.is_empty() else 1)

func _capture(prefix: String, width: int) -> void:
	var output = OS.get_environment("COGAME_MEMORY_PREVIEW_DIR")
	if not output.is_empty():
		var name = "%s-%s-%d.png" % [prefix, OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), width]
		_expect(root.get_texture().get_image().save_png(output.path_join(name)) == OK, "Failed to save %s" % name)

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
