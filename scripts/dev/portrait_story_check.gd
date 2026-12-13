extends "res://scripts/dev/card_input_fixture.gd"

var scene
var body: RichTextLabel
var buttons: Array
var pixels: float

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Story checks require an isolated test home")
		quit(1)
		return
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.settings.repeat_run_assist = false
	scene.settings.reduced_motion = false
	body = scene.mobile_adv_body_text
	buttons = scene.mobile_adv_choice_buttons
	for bounds in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(540, 900), Vector2i(900, 1017)]:
		await _resize(bounds)
		pixels = float(root.size.x) / scene.get_viewport_rect().size.x
		for scale in [1.0, 1.3]:
			scene.settings.text_scale = scale
			await _ending(bounds.x == 320)
			if scale == 1.3:
				await _memory()
				if bounds.x == 320:
					await _long_page()
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25, true, false, true).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("PORTRAIT_STORY_OK")
	quit(0 if failures.is_empty() else 1)

func _ending(tutorial: bool) -> void:
	var data = scene.director.data
	scene.input_mode_manager.mode = "pointer"
	scene.state.reset(data.run_config, data.starting_deck(), 1 if tutorial else 2, {}, tutorial)
	scene.director._finish_instant_ending("ed_hospital" if tutorial else "ed_normal_clear", "")
	scene._refresh_ui()
	await _settle()
	var before = scene.state.to_dict()
	var rng = scene.director.rng.state
	var count = scene.story_paginator.pages.size()
	var scale = scene.settings.text_scale
	var context = "%s x%s" % [root.size, scale]
	_expect(count > 1 and body.is_visible_in_tree(), "Missing ending: " + context)
	_expect(body.get_theme_font_size("normal_font_size") * pixels >= 14 * scale, "Tiny text: " + context)
	for index in count:
		var start = buttons[0].global_position
		scene._advance_story_reveal(0.1)
		await process_frame
		_expect(scene.game_scroll.scroll_vertical == 0, "Page starts scrolled: " + context)
		if index == 1 and root.size.x == 390:
			await _rotate(0)
		_expect(start.is_equal_approx(buttons[0].global_position), "Reveal moved the button: " + context)
		if index == count - 1:
			await _show(buttons[0])
			var point = buttons[0].get_global_rect().get_center()
			await _pointer(point, true)
			_expect(buttons[0].button_pressed, "Missed held reveal: " + context)
			scene._advance_story_reveal(20)
			await _settle()
			await _pointer(point, false)
			_expect(scene.session_active and scene.state.phase == "ended", "Release started a new run or left the ending")
		else:
			scene._complete_story_reveal()
			await _settle()
		_expect(body.text.ends_with("―― %d / %d ――" % [index + 1, count]), "Page counter: " + context)
		_expect(body.get_content_height() <= body.size.y + 1, "Page clipped: " + context)
		if index == 1 and root.size.x == 390:
			await _rotate(1)
		if index == 1:
			_capture("ending")
		for i in scene.current_actions.size():
			var button = buttons[i]
			_expect(button.is_visible_in_tree() and button.size.y * pixels >= 43.9, "Small story button: " + context)
			_expect(button.get_theme_font_size("font_size") * pixels >= 12 * scale, "Tiny choice text: " + context)
		if index < count - 1:
			_expect(scene.current_actions[0].cmd == "story_next", "Next changed position: " + context)
			await _show(buttons[0])
			await _tap(buttons[0])
		else:
			_expect(scene.current_actions[0].cmd == ("back_to_title" if tutorial else "new_run"), "Wrong ending action")
	_expect(before == scene.state.to_dict() and rng == scene.director.rng.state, "Reading changed the run")
	if root.size.x == 390:
		await _show(buttons[0])
		await _gesture(buttons[0], "cancel" if scale == 1.0 else "swipe")
		_expect(scene.state.to_dict() == before, "Canceled touch started a new run")

func _rotate(index: int) -> void:
	var position = scene.story_paginator.page_index
	var revealed = body.visible_characters
	scene.input_mode_manager.mode = "keyboard"
	buttons[index].grab_focus()
	await _resize(Vector2i(1280, 720))
	if scene._use_landscape_pixel_story():
		_expect(not body.fit_content and body.get_theme_font_size("normal_font_size") == roundi(22 * scene.settings.text_scale), "Portrait sizing persisted on rotation")
	await _resize(Vector2i(390, 844))
	_expect(buttons[index].has_focus(), "Rotation lost the story button")
	_expect(position == scene.story_paginator.page_index and revealed == body.visible_characters, "Rotation changed page progress")
	root.gui_release_focus()
	scene.input_mode_manager.mode = "pointer"

func _memory() -> void:
	var data = scene.director.data
	scene.state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	scene.state.phase = "memory_choice"
	scene.state.day = 2
	scene.state.pending_memory_boss = data.boss_for_day(2)
	scene.state.st = 55
	scene.state.backflow_total_count = 14
	scene._refresh_ui()
	for i in scene.story_paginator.pages.size():
		scene._complete_story_reveal()
		if scene.story_paginator.has_next():
			scene._change_story_page(1)
	await _settle()
	_capture("choices")
	await _show(buttons[1])
	await _tap(buttons[1])
	var preview = scene.mobile_event_choice_preview
	_expect(preview.card_center.is_visible_in_tree(), "Missing memory card")
	var face = scene.card_copy_presenter.card_face(scene._memory_touch_card(), scene)
	_expect(preview.card_detail.is_visible_in_tree() and preview.card_detail.text.contains(face.effect) and preview.card_detail.text.contains(face.aftermath), "Missing memory rules")
	_expect(preview.effect_label.text.contains("予約 +1回"), "Missing backflow reservation")
	_capture("preview")
	for button in [preview.back_button, preview.execute_button]:
		_expect(button.size.y * pixels >= 43.9 and scene.game_scroll.get_global_rect().encloses(button.get_global_rect()), "Confirmation unreachable at %s" % root.size)
	root.gui_release_focus()
	scene.input_mode_manager.mode = "touch"
	await _pad(JOY_BUTTON_A)
	_expect(preview.back_button.has_focus() and scene.state.phase == "memory_choice", "First pad input confirmed")
	await _pad(JOY_BUTTON_B)
	_expect(not preview.panel.visible and buttons[1].has_focus(), "Lost selected memory on cancel")
	_expect(scene.game_scroll.get_global_rect().encloses(buttons[1].get_global_rect()), "Focused choice outside scroll after cancel")
	var before = scene.state.to_dict()
	var rng = scene.director.rng.state
	await _show(buttons[2])
	await _gesture(buttons[2], "tap")
	await _gesture(preview.back_button, "tap")
	_expect(not preview.panel.visible and scene.game_scroll.get_global_rect().encloses(buttons[2].get_global_rect()), "Touch cancel lost the selected memory")
	await _show(buttons[1])
	await _gesture(buttons[1], "tap")
	var gestures = ["cancel", "swipe"]
	if root.size.x == 320:
		gestures.append("scroll")
	for gesture in gestures:
		await _gesture(preview.execute_button, gesture)
		if gesture == "scroll":
			_expect(scene.game_scroll.scroll_vertical > 0, "Small drag did not scroll the story")
		if not preview.panel.is_visible_in_tree() or before != scene.state.to_dict() or rng != scene.director.rng.state:
			_expect(false, "Unintended confirmation on " + gesture)
			return
	if root.size.x == 390:
		await _gesture(preview.execute_button, "rotate")
		_expect(before == scene.state.to_dict() and rng == scene.director.rng.state, "Rotation confirmed a choice")
		if not preview.panel.is_visible_in_tree():
			return
	await _gesture(preview.back_button, "tap")

func _long_page() -> void:
	await _resize(Vector2i(320, 340))
	var data = scene.director.data
	scene.state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	scene.state.phase = "event"
	scene.state.current_event = data.get_event("ev_loop2_nap_drip").duplicate(true)
	scene.state.current_event.text = "一行目。\n二行目。\n三行目。\n" + "長い本文の確認。".repeat(21)
	scene.input_mode_manager.mode = "keyboard"
	scene._refresh_ui()
	await _settle()
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	if scene.story_paginator.page_index == 0:
		_expect(scene.game_scroll.get_global_rect().encloses(buttons[0].get_global_rect()), "First page navigation not brought into view")
		await _pad(JOY_BUTTON_A)
	_expect(scene.story_paginator.page_index == 1 and scene.game_scroll.scroll_vertical == 0, "Long page skipped its first line %d / %d" % [scene.story_paginator.page_index, scene.game_scroll.scroll_vertical])
	await _pad(JOY_BUTTON_A)
	_expect(body.get_content_height() <= body.size.y + 1 and not scene.game_scroll.get_global_rect().encloses(buttons[0].get_global_rect()), "Long page must wrap beyond the viewport")
	_expect(scene.game_scroll.scroll_vertical == 0, "Reveal jumped to choices")
	await _pad(JOY_BUTTON_A)
	_expect(not scene.mobile_event_choice_preview.panel.visible and scene.state.phase == "event", "Confirmed an offscreen choice")
	_expect(scene.game_scroll.get_global_rect().encloses(buttons[0].get_global_rect()), "First choice not shown")
	for i in 4:
		if scene.game_scroll.scroll_vertical == 0:
			break
		await _pad(JOY_BUTTON_DPAD_UP)
	_expect(scene.game_scroll.scroll_vertical == 0, "Could not return to the text")
	for i in 4:
		if scene.game_scroll.get_global_rect().encloses(buttons[0].get_global_rect()):
			break
		await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_expect(buttons[1].has_focus() and scene.game_scroll.get_global_rect().encloses(buttons[1].get_global_rect()), "Could not navigate to the second choice")

func _show(button: Button) -> void:
	scene.game_scroll.ensure_control_visible(button)
	await process_frame
	_expect(scene.game_scroll.get_global_rect().encloses(button.get_global_rect()), "Story button unreachable at %s" % root.size)

func _capture(kind: String) -> void:
	var output = OS.get_environment("COGAME_STORY_QA_DIR")
	if output != "":
		var name = "story-%s-%s-%d-%s.png" % [kind, OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), root.size.x, scene.settings.text_scale]
		_expect(root.get_texture().get_image().save_png(output.path_join(name)) == OK, "Capture failed")
