extends SceneTree

var failures := []

func _init() -> void:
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
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("NIGHT_ROUTE_PREVIEW_OK")
	quit(0 if failures.is_empty() else 1)

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
