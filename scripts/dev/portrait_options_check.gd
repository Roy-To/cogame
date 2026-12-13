extends "res://scripts/dev/card_input_fixture.gd"

var scene

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Option checks require an isolated test home")
		quit(1)
		return
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.settings.reduced_motion = true
	for scale in [1.0, 1.3]:
		scene.settings.text_scale = scale
		for phase in ["rest", "relic_reward"]:
			await _resize(Vector2i(1280, 720))
			_prepare(phase)
			await _settle()
			var original = _metrics()
			var before = scene.state.to_dict()
			var rng = scene.director.rng.state
			for bounds in [Vector2i(320, 340), Vector2i(320, 568), Vector2i(390, 844), Vector2i(540, 900), Vector2i(900, 1017)]:
				await _resize(bounds)
				await _settle()
				_check_list()
				if phase == "relic_reward":
					for index in [0, 1]:
						scene._on_action_pressed(index)
						await _settle()
						_check_popup(index)
						scene._hide_relic_detail_popup()
						await _settle()
			await _resize(Vector2i(1280, 720))
			_expect(_metrics() == original, "Desktop measurements changed after rotation: %s" % phase)
			_expect(scene.state.to_dict() == before and scene.director.rng.state == rng, "Inspecting %s changed play" % phase)
	await _check_hidden_option()
	await _check_controls()
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("PORTRAIT_OPTIONS_OK")
	quit(0 if failures.is_empty() else 1)

func _prepare(phase: String) -> void:
	var data = scene.director.data
	var state = scene.state
	state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	state.phase = phase
	state.current_node_index = 0
	state.night_nodes = [{"kind": "rest" if phase == "rest" else "treasure", "next": [1]}, {"kind": "combat"}]
	state.hp = 43
	state.relics = ["shared_rusted_whetstone"]
	state.pending_backflow_count = 1
	if phase == "relic_reward":
		state.pending_return_phase = "night_map"
		state.pending_advance_node = true
		for id in ["elite_shadow_cup", "boss3_blue_silver_bracelet", "elite_eternal_hourglass"]:
			state.pending_relic_choices.append({"id": id})
	scene._refresh_ui()

func _metrics() -> Array:
	var row = scene.action_icon_label_visuals[0]
	return [scene.action_grid.columns, scene.action_buttons[0].custom_minimum_size, row.image.custom_minimum_size,
			row.title.get_theme_font_size("font_size"), row.detail.get_theme_font_size("font_size"), scene.action_hint_label.get_theme_font_size("font_size")]

func _pixels() -> float:
	return float(root.size.x) / scene.get_viewport_rect().size.x

func _check_list() -> void:
	var context = "%s %s x%s" % [scene.state.phase, root.size, scene.settings.text_scale]
	var unit = _pixels()
	var text = scene.settings.text_scale
	_expect(scene.action_grid.columns == 1, "Options must stack: " + context)
	_expect(not scene.action_scroll.get_v_scroll_bar().is_visible_in_tree(), "Nested option scroller: " + context)
	_expect(scene.action_hint_label.get_theme_font_size("font_size") * unit >= 11.5 * text, "Hint too small: " + context)
	var bottom = scene.action_hint_label.get_global_rect().end.y
	for i in 3:
		var row = scene.action_icon_label_visuals[i]
		var rect = scene.action_buttons[i].get_global_rect()
		_expect(rect.position.y >= bottom and rect.size.y * unit >= 44, "Short or overlapping option %d: %s" % [i, context])
		_expect(rect.end.x <= scene.get_viewport_rect().end.x and rect.position.x >= 0, "Option outside width: " + context)
		_expect(row.title.get_theme_font_size("font_size") * unit >= 14.5 * text and row.detail.get_theme_font_size("font_size") * unit >= 12.5 * text, "Small option copy: " + context)
		for control in [row.title, row.detail, row.image, row.badge]:
			if control.is_visible_in_tree():
				_expect(rect.grow(1).encloses(control.get_global_rect()), "Overflow in option %d: %s" % [i, context])
		bottom = rect.end.y
	_capture(scene.state.phase)

func _check_popup(index: int) -> void:
	var description = scene.relic_detail_description_label
	var panel = scene.relic_detail_overlay.find_children("*", "PanelContainer", false, false)[0]
	var unit = _pixels()
	var context = "%s x%s item %d" % [root.size, scene.settings.text_scale, index]
	_expect(scene.get_viewport_rect().encloses(panel.get_global_rect()), "Popup outside screen: " + context)
	_expect(panel.get_global_rect().get_center().distance_to(scene.get_viewport_rect().get_center()) < 2, "Popup not centered: " + context)
	_expect(description.get_theme_font_size("font_size") * unit * panel.scale.x >= 12.5 * scene.settings.text_scale, "Relic text too small: " + context)
	for button in [scene.relic_reward_button, scene.relic_detail_close_button]:
		_expect(button.is_visible_in_tree() and button.get_global_rect().size.y * unit >= 44 and panel.get_global_rect().encloses(button.get_global_rect()), "Small or clipped confirmation: " + context)
	_capture("popup-%d" % index)

func _capture(name: String) -> void:
	var path = OS.get_environment("COGAME_OPTIONS_DIR")
	if not path.is_empty() and root.size.x in [320, 390]:
		var file = "option-%s-%s-%dx%d-%d.png" % [OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), name, root.size.x, root.size.y, roundi(scene.settings.text_scale * 100)]
		_expect(root.get_texture().get_image().save_png(path.path_join(file)) == OK, "Cannot capture options")

func _check_hidden_option() -> void:
	await _resize(Vector2i(320, 340))
	_prepare("rest")
	await _settle()
	var last = scene.action_buttons[2]
	last.grab_focus()
	await _settle()
	var before = scene.state.to_dict()
	var view = scene.game_scroll.get_global_rect().intersection(scene.get_viewport_rect())
	for control in ["key", "pad", "keypad"]:
		scene.game_scroll.scroll_vertical = 0
		await _settle()
		_expect(last.has_focus() and not view.encloses(last.get_global_rect()), "Expected a hidden rest option")
		match control:
			"key": await _key(KEY_ENTER)
			"pad": await _pad(JOY_BUTTON_A)
			"keypad": await _key(KEY_KP_ENTER)
		_expect(before == scene.state.to_dict() and view.grow(1).encloses(last.get_global_rect()), "%s should reveal a hidden option before activation" % control)
	if scene.state.phase == "rest":
		await _key(KEY_ENTER)
		_expect(scene.state.phase == "card_reward", "Visible rest option not activated")

func _check_controls() -> void:
	await _resize(Vector2i(390, 844))
	for phase in ["rest", "relic_reward"]:
		_prepare(phase)
		await _settle()
		var before = scene.state.to_dict()
		for gesture in ["cancel", "swipe", "scroll", "rotate"]:
			await _gesture(scene.action_buttons[1], gesture)
			if before != scene.state.to_dict() or scene.relic_detail_overlay.visible:
				failures.append("%s activated %s" % [gesture, phase])
				scene._hide_relic_detail_popup()
				_prepare(phase)
				await _settle()
				break
	await _gesture(scene.action_buttons[1], "tap")
	_expect(scene.relic_detail_overlay.visible, "A fresh tap should open the relic details")
	for gesture in ["cancel", "swipe", "rotate"]:
		await _gesture(scene.relic_reward_button, gesture)
		if not scene.relic_detail_overlay.visible or scene.state.phase != "relic_reward":
			failures.append("%s granted a relic" % gesture)
			return
	await _gesture(scene.relic_reward_button, "tap")
	_expect(scene.state.phase == "night_map" and scene.state.relics.count("boss3_blue_silver_bracelet") == 1, "Tap did not grant exactly one relic")
