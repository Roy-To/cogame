extends "res://scripts/dev/card_input_fixture.gd"

var scene
var pixels: float

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Night map checks require an isolated profile")
		quit(1)
		return
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.settings.reduced_motion = true
	for bounds in [Vector2i(844, 390), Vector2i(568, 270), Vector2i(568, 230), Vector2i(828, 306), Vector2i(1024, 600)]:
		await _resize(bounds)
		pixels = root.size.x / scene.get_viewport_rect().size.x
		for tutorial in [true, false]:
			_prepare(tutorial)
			await _settle()
			if scene.mobile_night_panel.is_visible_in_tree():
				await _map()
				if not tutorial and bounds.x == 844:
					await _controls()
			else:
				_expect(false, "No horizontal map at %s" % bounds)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.2).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("BROWSER_NIGHT_MAP_OK")
	quit(0 if failures.is_empty() else 1)

func _prepare(tutorial: bool) -> void:
	var data = scene.director.data
	var state = scene.state
	scene.input_mode_manager.mode = "touch"
	scene.settings.text_scale = 1.0 if tutorial else 1.3
	state.reset(data.run_config, data.starting_deck(), 1 if tutorial else 2, {}, tutorial)
	state.tutorial_hints_seen = {"night_map": true}
	if not tutorial:
		state.day = 4
		state.pending_backflow_count = 2
		state.backflow_total_count = 14
		state.relics = ["shop_rotten_ring", "shop_golden_watch", "shared_worn_coin", "shop_rusted_amulet", "boss3_blue_silver_bracelet"]
	scene.director._open_night_map()
	scene._refresh_ui()

func _map() -> void:
	var bounds = scene.get_viewport_rect()
	var hud = scene.landscape_night_hud
	_expect(scene.current_background_path == scene.NIGHT_ROUTE_MAP_PATH, "Night artwork missing")
	var header = hud.panel.get_global_rect()
	_expect(hud.panel.is_visible_in_tree() and bounds.encloses(header), "Night header overflow at %s" % root.size)
	if not scene.state.relics.is_empty():
		var relics = hud.relic_flow.get_parent()
		_expect(relics.size.x * pixels >= 43.9 and header.encloses(relics.get_global_rect()), "Cannot inspect relics at %s" % root.size)
	_check_hint(hud.route_guide)
	var rects = []
	for i in scene.state.night_nodes.size():
		var button = scene.mobile_night_buttons[i]
		var rect = button.get_global_rect()
		var label = scene.mobile_night_button_visuals[i].label
		var context = "%s %d" % [root.size, i]
		var bar = scene.mobile_night_scroll.get_h_scroll_bar()
		var bottom = bar.global_position.y if bar.is_visible_in_tree() else bounds.end.y
		_expect(rect.position.y >= header.end.y and rect.end.y <= bottom, "Night target clipped %s (%.1f…%.1f vs %.1f…%.1f)" % [context, rect.position.y, rect.end.y, header.end.y, bottom])
		_expect(minf(rect.size.x, rect.size.y) * pixels >= 43.9, "Small target " + context)
		if not button.disabled:
			_expect(bounds.encloses(rect), "Reachable destination hidden " + context)
		for other in rects:
			_expect(not rect.intersects(other), "Night target overlap " + context)
		rects.append(rect)
		_expect(label.is_visible_in_tree() and label.text.contains(scene.state.night_nodes[i].label), "Missing night label " + context)
		_expect(label.get_theme_font_size("font_size") * pixels >= 11.5 * scene.settings.text_scale, "Small caption " + context)
		_expect(rect.grow(1).encloses(label.get_global_rect()) and label.get_visible_line_count() == label.get_line_count(), "Clipped caption " + context)
	var first = scene.mobile_night_buttons[scene._available_route_indices()[0]]
	var before = first.get_global_rect()
	_capture("map")
	first.button_down.emit()
	await _settle()
	_expect(hud.route_guide.text.contains("次") and hud.route_guide.get_theme_font_size("font_size") * pixels >= 11.5, "Missing readable route hint")
	_check_hint(hud.route_guide)
	_expect(first.get_global_rect() == before and bounds.encloses(hud.panel.get_global_rect()), "Preview displaced destinations")
	_capture("paths")
	first.button_up.emit()
	scene.night_preview.clear()

func _check_hint(label: Label) -> void:
	var font = label.get_theme_font("font")
	var width = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	_expect(width <= label.size.x, "Clipped map hint at %s: %s" % [root.size, label.text])

func _controls() -> void:
	var first = scene.mobile_night_buttons[scene._available_route_indices()[0]]
	var before = scene.state.to_dict()
	var rng = scene.director.rng.state
	_expect(scene.director.save_run(), "Cannot save initial route")
	var file = scene.director.save_manager._slot_path()
	var saved = FileAccess.get_file_as_string(file)
	await _swipe(first)
	# Browsers can take the last release when the tab goes to the background.
	var held = first.get_global_rect().get_center()
	await _touch(held, 3, true)
	await _pointer(held, true, InputEvent.DEVICE_ID_EMULATION)
	scene._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_expect(scene.mobile_night_scroll_touch_index == -1 and not scene.mobile_night_scroll_dragging and scene.night_preview.candidate == -1, "Blur kept a held route")
	await _touch(held, 3, false)
	await _pointer(held, false, InputEvent.DEVICE_ID_EMULATION)
	for kind in ["cancel", "swipe", "vertical"]:
		await _gesture(first, kind)
		_expect(scene.night_preview.candidate == -1, "Canceled " + kind + " kept the preview")
	_expect(scene.mobile_night_scroll_touch_index == -1, "Vertical movement kept the previous finger")
	await _swipe(first, 4)
	var point = first.get_global_rect().get_center()
	await _touch(point, 0, true)
	await _pointer(point, true, InputEvent.DEVICE_ID_EMULATION)
	await _resize(Vector2i(390, 844))
	_expect(scene.current_background_path == scene._night_map_background_path(), "Stale vertical artwork")
	await _resize(Vector2i(844, 390))
	await _touch(point, 0, false)
	await _pointer(point, false, InputEvent.DEVICE_ID_EMULATION)
	await _settle()
	_expect(scene.current_background_path == scene.NIGHT_ROUTE_MAP_PATH, "Stale horizontal artwork")
	_expect(scene.state.to_dict() == before and scene.director.rng.state == rng and FileAccess.get_file_as_string(file) == saved, "Reading or rotating changed the route")
	point = first.get_global_rect().get_center()
	await _touch(point, 0, true)
	await _pointer(point, true, InputEvent.DEVICE_ID_EMULATION)
	var drag = InputEventScreenDrag.new()
	drag.relative = Vector2(4 / pixels, 0)
	drag.position = point + drag.relative
	root.push_input(drag, true)
	await process_frame
	await _touch(drag.position, 0, false)
	await _pointer(drag.position, false, InputEvent.DEVICE_ID_EMULATION)
	await _settle()
	_expect(scene.state.phase != "night_map" and FileAccess.get_file_as_string(file) != saved, "A slight wobble canceled the tap")

func _swipe(button: Button, finger: int = 0) -> void:
	var map = scene.mobile_night_scroll
	var start = button.get_global_rect().get_center()
	start.x += button.size.x * 0.3
	var delta = Vector2(-12 / pixels, 0)
	var original = map.scroll_horizontal
	await _touch(start, finger, true)
	await _pointer(start, true, InputEvent.DEVICE_ID_EMULATION)
	for step in range(1, 7):
		var event = InputEventScreenDrag.new()
		event.index = finger
		event.relative = delta
		event.position = start + step * delta
		root.push_input(event, true)
		await process_frame
		await process_frame
	var end = start + 6 * delta
	await _touch(end, finger, false)
	await _pointer(end, false, InputEvent.DEVICE_ID_EMULATION)
	await _settle()
	var distance = (map.scroll_horizontal - original) * pixels
	_expect(absf(distance - 72) <= 2.0, "Swiped 72 pixels, moved %.1f" % distance)
	_expect(scene.state.phase == "night_map" and scene.night_preview.candidate == -1, "Drag selected a route")
	map.scroll_horizontal = original
	await _settle()

func _capture(kind: String) -> void:
	var dir = OS.get_environment("COGAME_ROUTE_QA_DIR")
	if not dir.is_empty() and root.size.x in [568, 844]:
		var name = "night-%s-%s-%dx%d-%s.png" % [kind, OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), root.size.x, root.size.y, scene.settings.text_scale]
		_expect(root.get_texture().get_image().save_png(dir.path_join(name)) == OK, "Cannot capture " + name)
