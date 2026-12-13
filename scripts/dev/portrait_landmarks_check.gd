extends "res://scripts/dev/card_input_fixture.gd"

var scene

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Location checks require an isolated test home")
		quit(1)
		return
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.settings.reduced_motion = true
	for scale in [1.0, 1.3]:
		scene.settings.text_scale = scale
		for tutorial in [true, false]:
			for phase in ["day", "night_map"]:
				await _resize(Vector2i(1280, 720))
				_prepare(tutorial, phase)
				await _settle()
				var original = _metrics()
				var before = scene.state.to_dict()
				var rng = scene.director.rng.state
				for bounds in [Vector2i(320, 568), Vector2i(390, 658), Vector2i(390, 844), Vector2i(540, 900), Vector2i(900, 1017)]:
					await _resize(bounds)
					await _settle()
					if phase == "day":
						_day(tutorial)
					else:
						_night()
					_capture(phase, tutorial)
				await _resize(Vector2i(1280, 720))
				await _settle()
				_expect(_metrics() == original, "Landscape changed after rotation: %s" % phase)
				_expect(before == scene.state.to_dict() and rng == scene.director.rng.state, "Layout changed play: %s" % phase)
	await _controls()
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("PORTRAIT_LANDMARKS_OK")
	quit(0 if failures.is_empty() else 1)

func _prepare(tutorial: bool, phase: String) -> void:
	var data = scene.director.data
	var state = scene.state
	state.reset(data.run_config, data.starting_deck(), 1 if tutorial else 2, {}, tutorial)
	state.day = 1 if tutorial else 5
	state.tutorial_hints_seen = {"day_intro": true, "night_map": true}
	state.phase = "day"
	state.day_actions_left = 2
	if phase == "night_map":
		scene.director._open_night_map()
	scene._refresh_ui()
	scene.game_scroll.scroll_vertical = 0

func _metrics() -> Array:
	return [scene.mobile_day_panel.visible, scene.action_panel_node.visible, scene.action_grid.columns,
		scene.footer_label.visible, scene.header_blurb.visible, scene.app_title_label.visible,
		scene.action_buttons[0].text, scene.action_buttons[0].custom_minimum_size]

func _pixels() -> float:
	return float(root.size.x) / scene.get_viewport_rect().size.x

func _day(tutorial: bool) -> void:
	var context = "%s x%s" % [root.size, scene.settings.text_scale]
	var pixels = _pixels()
	var map = scene.mobile_day_home_map_rect if tutorial else scene.mobile_day_map_rect
	var bottom = map.get_global_rect().end.y
	var right = 0
	_expect(not scene.footer_label.is_visible_in_tree(), "Save path still on screen: " + context)
	_expect(scene.action_grid.columns == 1 and not scene.action_scroll.get_v_scroll_bar().is_visible_in_tree(), "Nested day scroll: " + context)
	var actions = scene.current_actions
	for i in 5:
		var button = scene.mobile_day_buttons[i]
		var rect = button.get_global_rect()
		var note = "%d at %s" % [i, context]
		_expect(map.get_global_rect().grow(1).encloses(rect) and rect.position.x >= right, "Landmark overlap " + note)
		right = rect.end.x
		_expect(rect.size.x * pixels >= 44 and rect.size.y * pixels >= 44, "Short landmark " + note)
		_expect(button.get_theme_font_size("font_size") * pixels >= 11.4, "Tiny landmark " + note)
		button = scene.action_buttons[i]
		rect = button.get_global_rect()
		var row = scene.action_icon_label_visuals[i]
		_expect(button.is_visible_in_tree() and rect.position.y >= bottom and rect.size.y * pixels >= 44, "Short or obscured choice " + note)
		_expect(row.root.is_visible_in_tree() and rect.grow(1).encloses(row.root.get_global_rect()), "Clipped day row " + note)
		_expect(row.title.text == actions[i].label.get_slice("\n", 0) and not row.detail.text.is_empty(), "Missing day details " + note)
		_expect(row.detail.get_theme_font_size("font_size") * pixels >= 12 * scene.settings.text_scale, "Small details " + note)
		_expect(button.disabled == scene.mobile_day_buttons[i].disabled, "Inconsistent landmark lock " + note)
		bottom = rect.end.y
	var last = scene.action_icon_label_visuals[4].detail.text
	_expect(("Day2" in last) if tutorial else last == scene._reading_action_detail(), "Missing reading status " + context)

func _night() -> void:
	var rectangles = []
	var context = "%s x%s" % [root.size, scene.settings.text_scale]
	var available = scene._available_route_indices()
	for i in scene.state.night_nodes.size():
		var button = scene.mobile_night_buttons[i]
		var rect = button.get_global_rect()
		var copy = scene.mobile_night_button_visuals[i].label
		var note = "%d at %s" % [i, context]
		_expect(minf(rect.size.x, rect.size.y) * _pixels() >= 43.99, "Small night target " + note)
		_expect(copy.is_visible_in_tree() and not copy.text.is_empty() and copy.get_line_count() == 1, "Missing night label " + note)
		_expect(rect.grow(1).encloses(copy.get_global_rect()), "Clipped night label " + note)
		_expect(rect.position.x >= 0 and rect.end.x <= scene.get_viewport_rect().end.x, "Night target outside width " + note)
		for other in rectangles:
			_expect(not rect.intersects(other), "Night targets overlap " + note)
		rectangles.append(rect)
		if i in available:
			_expect(scene.game_scroll.get_global_rect().grow(1).encloses(rect), "Offscreen start " + note)
	# The first touch starts with a zero-width, hidden Label. Measure the
	# preview immediately, before any hover or second redraw can correct it.
	for i in available:
		scene.mobile_night_buttons[i].button_down.emit()
		var hint = scene.night_preview.portrait_hint
		var box = hint.get_global_rect()
		_expect(hint.is_visible_in_tree() and box.size.y > 0 and hint.get_visible_line_count() == hint.get_line_count(), "Clipped route summary " + context)
		_expect(scene.game_scroll.get_global_rect().grow(1).encloses(box), "Route summary outside screen " + context)
		for rect in rectangles:
			_expect(not box.intersects(rect), "Route summary hides a landmark " + context)
		scene.night_preview.clear()

func _capture(phase: String, tutorial: bool) -> void:
	var dir = OS.get_environment("COGAME_OPTIONS_DIR")
	if not dir.is_empty() and (root.size == Vector2i(390, 844) or root.size == Vector2i(320, 568)):
		var file = "locations-%s-%s-%s-%d-%d.png" % [OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), phase, "home" if tutorial else "ward", root.size.x, roundi(scene.settings.text_scale * 100)]
		_expect(root.get_texture().get_image().save_png(dir.path_join(file)) == OK, "Cannot capture " + phase)

func _controls() -> void:
	await _resize(Vector2i(390, 844))
	_prepare(true, "day")
	await _settle()
	var landmark = scene.mobile_day_buttons[2]
	landmark.grab_focus()
	await _resize(Vector2i(390, 658))
	_expect(landmark.has_focus(), "Browser height change moved focus off the map")
	var row = scene.action_buttons[2]
	row.grab_focus()
	await _resize(Vector2i(320, 568))
	_expect(row.has_focus(), "Resize moved focus off the day list")
	row.release_focus()
	var option = scene.action_buttons[1]
	for gesture in ["cancel", "swipe", "tap"]:
		scene.game_scroll.ensure_control_visible(option)
		await _settle()
		await _gesture(option, gesture)
		_expect(scene.state.day_actions_left == (1 if gesture == "tap" else 2), "Day list action: " + gesture)
	scene.save_retry_button.show()
	await _settle()
	var retry = scene.save_retry_button.get_global_rect()
	_expect(retry.size.y * _pixels() >= 44 and scene.get_viewport_rect().encloses(retry), "Short or clipped save retry")
	scene.save_retry_button.hide()
