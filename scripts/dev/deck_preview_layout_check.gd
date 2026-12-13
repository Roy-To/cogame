extends SceneTree

const State = preload("res://scripts/core/run_state.gd")
const Director = preload("res://scripts/core/run_director.gd")
const SIZES = [
	Vector2i(1280, 720), Vector2i(540, 900), Vector2i(390, 844), Vector2i(320, 568),
	Vector2i(900, 1017), Vector2i(844, 390), Vector2i(1280, 720), Vector2i(390, 844)
]

var scene
var failures := []

func _init() -> void:
	OS.unset_environment("COGAME_AUTO_LOAD_SLOT")
	_run.call_deferred()

func _run() -> void:
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.session_active = true
	scene.title_overlay.hide()
	scene.game_root.show()
	scene.state = State.new()
	scene.director = Director.new()
	scene.director.setup(scene.state, 93, false)
	scene.settings.reduced_motion = true
	for scale in [1.0, 1.3]:
		scene.settings.text_scale = scale
		scene._apply_accessibility_settings()
		for mode in ["inspect", "upgrade", "remove", "reward"]:
			await _exercise(mode)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("DECK_PREVIEW_LAYOUT_OK")
	quit(0 if failures.is_empty() else 1)

func _exercise(mode: String) -> void:
	var state = scene.state
	var data = scene.director.data
	var card = data.get_card("rare_anchor") if mode == "upgrade" else data.get_card("atk_alarm_spike")
	state.reset(data.run_config, [card, data.get_card("def_defend")], 2, {}, false)
	state.phase = "day"
	state.mp = 70
	match mode:
		"upgrade": scene.director._open_card_upgrade("day", false)
		"remove":
			scene.director._open_card_delete("day", false)
			state.pending_shop_remove_cost = 15
		"reward":
			state.phase = "card_reward"
			state.deck.append(data.get_card("pwr_repeating_night"))
			state.pending_card_choices = [card]
	scene._refresh_ui()
	if mode == "inspect":
		scene._show_deck_overlay()
	var before = state.to_dict()
	var rng = scene.director.rng.state
	if mode == "reward":
		scene._show_card_reward_preview(0)
	else:
		for button in scene.deck_card_buttons:
			if button.get_meta("deck_card").id == card.id:
				button.pressed.emit()
				break
	var close = scene.deck_preview_close_button
	close.grab_focus()
	for bounds in SIZES:
		root.size = bounds
		DisplayServer.window_set_size(bounds)
		for i in range(4):
			await process_frame
		_check(mode, bounds)
		if not close.has_focus() or scene.deck_preview_visual.name.text != card.name:
			failures.append("Selection lost during rotation " + mode)
		var path = OS.get_environment("COGAME_DECK_PREVIEW_DIR")
		if path != "" and bounds.x == 390 and scene.settings.text_scale == 1.3:
			var name = "detail-%s-%s.png" % [OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), mode]
			if root.get_texture().get_image().save_png(path.path_join(name)) != OK:
				failures.append("Could not capture " + name)
	var point = _rect(close).get_center()
	for down in [true, false]:
		var event = InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	var context = "%s at %s / %s" % [mode, root.size, scene.settings.text_scale]
	if scene.deck_preview_overlay.visible:
		failures.append("Pointer missed close button " + context + " " + str(_rect(close)))
	var after = state.to_dict()
	if after != before:
		failures.append("Closing changed state " + context + " " + str(before.keys().filter(func(key): return before[key] != after.get(key))))
	if scene.director.rng.state != rng:
		failures.append("Closing consumed RNG " + context)
	scene._hide_deck_overlay()

func _check(mode: String, bounds: Vector2i) -> void:
	var context = "%s at %s / %s" % [mode, bounds, scene.settings.text_scale]
	var screen = scene.get_viewport_rect()
	var pixels = float(root.size.y) / screen.size.y
	var card = _rect(scene.deck_preview_card)
	var controls = [scene.deck_preview_card, scene.deck_preview_close_button]
	if mode == "upgrade":
		controls.append_array([scene.deck_preview_before_label, scene.deck_preview_after_label, scene.deck_preview_upgrade_arrow, scene.deck_preview_upgrade_card])
		if not scene.deck_preview_upgrade_visual.effect.text.contains("-35%"):
			failures.append("Lost upgrade text " + context)
		for visual in [scene.deck_preview_visual, scene.deck_preview_upgrade_visual]:
			if visual.effect.get_content_height() > visual.effect.size.y + 1 or not _rect(visual.root).grow(1).encloses(_rect(visual.effect)):
				failures.append("Hidden upgrade copy " + context)
	if mode in ["upgrade", "remove"]:
		controls.append(scene.deck_preview_delete_button)
	if mode == "reward":
		controls.append_array([scene.deck_preview_reward_button, scene.deck_controller.reward_fit])
		var hint = scene.deck_controller.reward_fit.hint
		if hint.get_line_count() != hint.get_visible_line_count():
			failures.append("Clipped combination hint " + context)
	if bounds.x < bounds.y:
		var min_width = 0.40 if mode in ["upgrade", "reward"] else 0.55
		if card.size.x < minf(screen.size.x * min_width, 280.0 / pixels):
			failures.append("Preview too small " + context)
	var rects = []
	for control in controls:
		var rect = _rect(control)
		if not control.is_visible_in_tree() or not screen.encloses(rect):
			failures.append("Clipped preview " + context + " " + str(rect))
		for previous in rects:
			if rect.intersects(previous):
				failures.append("Overlapping controls " + context + " " + str(rect))
		if control is Button and rect.size.y * pixels < 43.99:
			failures.append("Small touch target " + context)
		rects.append(rect)

func _rect(control: Control) -> Rect2:
	return control.get_global_transform() * Rect2(Vector2.ZERO, control.size)
