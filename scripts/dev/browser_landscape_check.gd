extends "res://scripts/dev/card_input_fixture.gd"

var scene
var pixels: float

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Landscape checks require an isolated profile")
		quit(1)
		return
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.settings.reduced_motion = true
	scene.settings.repeat_run_assist = false
	for bounds in [Vector2i(844, 390), Vector2i(568, 270), Vector2i(828, 306), Vector2i(1024, 600)]:
		await _resize(bounds)
		pixels = root.size.x / scene.get_viewport_rect().size.x
		for scale in [1.0, 1.3]:
			scene.settings.text_scale = scale
			await _day(scale == 1.0)
			await _story("event")
			if scale == 1.3:
				await _story("memory_choice")
				await _story("final_choice")
	await _pages()
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("BROWSER_LANDSCAPE_OK")
	quit(0 if failures.is_empty() else 1)

func _reset(tutorial: bool = false) -> void:
	var data = scene.director.data
	var state = scene.state
	state.reset(data.run_config, data.starting_deck(), 1 if tutorial else 2, {}, tutorial)
	state.tutorial_hints_seen = {"day_intro": true}
	state.day = 1 if tutorial else 2
	state.phase = "day"
	state.day_actions_left = 2
	scene.input_mode_manager.mode = "touch"

func _day(tutorial: bool) -> void:
	_reset(tutorial)
	scene.state.last_message = "昼の残り行動は 2。" if tutorial else "MP +2\n昼の残り行動は 2。"
	if not tutorial:
		scene.state.relics = ["shop_rotten_ring", "shop_golden_watch"]
		scene.state.pending_backflow_count = 2
		scene.state.backflow_total_count = 14
	scene._refresh_ui()
	await _settle()
	_capture("day")
	_expect(scene.mobile_day_panel.is_visible_in_tree(), "No map at %s" % root.size)
	if not scene.mobile_day_panel.is_visible_in_tree():
		return
	_header(scene.landscape_day_hud)
	var result = scene.mobile_day_message_text.text
	_expect(result.count("残り行動") == 1 and result.contains("夜" if tutorial else "MP +2"), "Missing or repeated day feedback")
	for button in scene.mobile_day_buttons:
		_check_button(button)
	_expect(scene.get_viewport_rect().encloses(scene.mobile_day_message_panel.get_global_rect()), "Missing day feedback")
	var before = scene.state.to_dict()
	await _gesture(scene.mobile_day_buttons[0], "cancel")
	_expect(before == scene.state.to_dict(), "Canceled tap spent a day action")

func _header(hud: Dictionary) -> void:
	var screen = scene.get_viewport_rect()
	_expect(hud.panel.is_visible_in_tree() and screen.encloses(hud.panel.get_global_rect()), "Header clipped at %s" % root.size)
	for b in hud.panel.find_children("*", "Button", true, false):
		if b.is_visible_in_tree():
			_check_button(b)
	for key in ["hp", "mp", "backflow"]:
		var value = hud.resource_values[key]
		_expect(value.is_visible_in_tree() and value.get_theme_font_size("font_size") * pixels >= 11.5, "Tiny " + key)

func _check_button(button: Button) -> void:
	var rect = button.get_global_rect()
	_expect(button.is_visible_in_tree() and rect.size.y * pixels >= 43.9 and rect.size.x * pixels >= 43.9, "Small control at %s: %s" % [root.size, button.text])
	_expect(scene.get_viewport_rect().encloses(rect), "Clipped at %s: %s %s" % [root.size, button.text, rect])
	if button.text != "":
		_expect(button.get_theme_font_size("font_size") * pixels >= 11.5, "Tiny label: " + button.text)

func _story(phase: String) -> void:
	_reset()
	var state = scene.state
	state.phase = phase
	state.st = 55
	state.last_message = "目を開けますか。"
	if phase == "event":
		state.current_event = scene.director.data.get_event("ev_loop2_nap_drip").duplicate(true)
	elif phase == "memory_choice":
		state.pending_memory_boss = scene.director.data.boss_for_day(2)
	scene._refresh_ui()
	while scene.story_paginator.has_next():
		scene._change_story_page(1)
	await _settle()
	_capture(phase)
	var body = scene.mobile_adv_body_text
	_expect(body.is_visible_in_tree(), "Desktop story on phone: " + phase)
	if not body.is_visible_in_tree():
		return
	_header(scene.landscape_adv_hud)
	_expect(body.get_theme_font_size("normal_font_size") * pixels >= 14 * scene.settings.text_scale, "Small text: " + phase)
	var button = scene.mobile_adv_choice_buttons[1]
	_expect(body.get_global_rect().end.x <= button.global_position.x, "Expected side-by-side story at %s" % root.size)
	# With enlarged text the complete set of choices can require scrolling.
	var frame = scene.game_scroll.get_global_rect()
	var top = body.global_position.y
	_expect(top >= frame.position.y and top + body.get_theme_font_size("normal_font_size") <= frame.end.y, "Opening line hidden at %s: %s" % [root.size, phase])
	if not frame.encloses(button.get_global_rect()):
		_expect(scene.game_scroll.get_v_scroll_bar().visible, "Cannot reach the next choice: " + phase)
		scene.game_scroll.ensure_control_visible(button)
		await _settle()
	_check_button(button)
	var before = state.to_dict()
	var rng = scene.director.rng.state
	await _gesture(button, "tap")
	var preview = scene.mobile_event_choice_preview
	_capture(phase + "-preview")
	_expect(preview.panel.is_visible_in_tree() and scene.event_choice_confirm_index == 1, "No preview of " + phase)
	if not preview.panel.is_visible_in_tree():
		return
	if phase == "memory_choice":
		_expect(preview.card_detail.is_visible_in_tree() and preview.effect_label.text.contains("予約"), "Missing memory rules")
	for action in [preview.back_button, preview.execute_button]:
		_check_button(action)
	await _gesture(preview.execute_button, "cancel")
	if phase == "memory_choice" and root.size.x == 568:
		scene.input_mode_manager.mode = "keyboard"
		preview.execute_button.grab_focus()
		scene.game_scroll.scroll_vertical = 0
		await _settle()
		_expect(not frame.encloses(preview.execute_button.get_global_rect()), "Need a scrolled-off confirmation")
		await _key(KEY_ENTER)
		_expect(preview.panel.visible and before == state.to_dict() and rng == scene.director.rng.state, "Confirmed offscreen")
		if not preview.panel.visible:
			return
		_check_button(preview.execute_button)
	if root.size.x == 844:
		var bounds = root.size
		await _resize(Vector2i(390, 844))
		_expect(preview.panel.is_visible_in_tree() and scene.event_choice_confirm_index == 1, "Lost pending choice in portrait")
		await _resize(bounds)
		_expect(preview.panel.is_visible_in_tree() and scene.event_choice_confirm_index == 1, "Lost pending choice in landscape")
	await _gesture(preview.back_button, "tap")
	_expect(not preview.panel.visible and before == state.to_dict() and rng == scene.director.rng.state, "Reading or cancel changed " + phase)
	_expect(frame.encloses(button.get_global_rect()), "Cancel lost the selected choice in " + phase)

func _pages() -> void:
	_reset(true)
	scene.director._finish_instant_ending("ed_hospital", "")
	scene._refresh_ui()
	await _settle()
	var pages = scene.story_paginator.pages.size()
	_expect(pages >= 3, "Need an ending with multiple pages")
	for index in range(pages - 1):
		_expect(scene.current_actions[0].cmd == "story_next", "Reading forward changed to back at page %d" % (index + 1))
		if scene.current_actions[0].cmd != "story_next":
			return
		if index > 0:
			_expect(scene.current_actions[1].cmd == "story_previous", "Missing previous page")
		await _tap(scene.mobile_adv_choice_buttons[0] if scene.mobile_adv_panel.visible else scene.action_buttons[0])
		_expect(scene.story_paginator.page_index == index + 1, "Could not advance page")

func _capture(label: String) -> void:
	var folder = OS.get_environment("COGAME_STORY_QA_DIR")
	if not folder.is_empty() and root.size.x in [844, 568]:
		var file = "wide-%s-%s-%d-%s.png" % [label, OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), root.size.x, scene.settings.text_scale]
		_expect(root.get_texture().get_image().save_png(folder.path_join(file)) == OK, "Cannot capture " + label)
