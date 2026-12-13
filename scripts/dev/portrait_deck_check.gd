extends "res://scripts/dev/card_input_fixture.gd"

var scene
var scroll: ScrollContainer
var filters
var sizes = [Vector2i(320, 568), Vector2i(390, 844), Vector2i(540, 900), Vector2i(900, 1017)]

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Deck interaction checks require an isolated test home")
		quit(1)
		return
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scroll = scene.deck_canvas.get_parent()
	filters = scene.deck_controller.filters
	var data = scene.director.data
	scene.settings.reduced_motion = true
	scene.state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	scene.state.phase = "day"
	for id in ["curse_grit", "mem_morning_breath", "pwr_waking", "atk_room_collapse", "atk_quick_cut", "atk_three_slices", "skl_breath"]:
		scene.state.deck.append(data.get_card(id))
	for scale in [1.0, 1.3]:
		scene.settings.text_scale = scale
		scene._refresh_ui()
		await _resize(Vector2i(1280, 720))
		var before = scene.state.to_dict()
		var rng = scene.director.rng.state
		scene._show_deck_overlay()
		await _settle()
		var original = _metrics()
		for bounds in sizes:
			await _resize(bounds)
			_grid(bounds, scale)
		await _resize(Vector2i(1280, 720))
		_expect(_metrics() == original, "Deck stacks or controls changed after rotation at %s" % scale)
		await _resize(Vector2i(390, 844))
		await _navigation()
		_expect(scene.state.to_dict() == before and scene.director.rng.state == rng, "Browsing changed the run")
		scene._hide_deck_overlay()
	await _mutations()
	await _piles()
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("PORTRAIT_DECK_OK")
	quit(0 if failures.is_empty() else 1)

func _metrics() -> Array:
	var result = [scene.deck_summary_label.get_theme_font_size("font_size"), scene.deck_close_button.size, filters.size]
	for heading in scene.deck_controller.list_layout.headings:
		result.append(heading.get_rect())
	for button in scene.deck_card_buttons:
		result.append([button.position, button.size, button.get_meta("deck_card").id])
	return result

func _grid(bounds: Vector2i, scale: float) -> void:
	var tag = "%s, text %s" % [bounds, scale]
	var area = scene.get_viewport_rect()
	var pixels = bounds.x / area.size.x
	var controls = filters.types.values() + filters.costs.values() + [filters.reset_button, scene.deck_close_button]
	for button in controls:
		var rect = button.get_global_rect()
		_expect(area.grow(1).encloses(rect) and not rect.intersects(scroll.get_global_rect()), "Control outside header " + tag)
		_expect(rect.size.y * pixels >= 43.9 and button.get_theme_font_size("font_size") * pixels >= 10.5, "Tiny control %s at %s" % [button.text, tag])
	_expect(scene.deck_summary_label.get_theme_font_size("font_size") * pixels >= 14.5, "Tiny title " + tag)
	_expect(not scroll.get_h_scroll_bar().visible, "Horizontal overflow " + tag)
	var previous = []
	for i in range(scene.deck_card_buttons.size()):
		var button = scene.deck_card_buttons[i]
		var rect = button.get_rect()
		var visual = scene.deck_card_visuals[i]
		var card = button.get_meta("deck_card")
		_expect(rect.size.x * pixels >= minf(0.34 * bounds.x, 148), "Card too small at " + tag)
		_expect(rect.size.y <= scroll.size.y + 1 and rect.end.x <= scroll.size.x + 1, "Card cannot fit in deck " + tag)
		_expect(visual.name.text == card.name and visual.name.get_line_count() == 1, "Wrong name or wrapped title " + tag)
		_expect(visual.root.get_global_rect().grow(1).encloses(visual.effect.get_global_rect()), "Effect outside card " + tag)
		for other in previous:
			if rect.intersects(other):
				_expect(false, "Overlapping cards " + tag)
				break
		previous.append(rect)
	if bounds.x == 390:
		_capture("cards-%d" % roundi(scale * 100))

func _navigation() -> void:
	var from = scroll.get_global_rect().get_center()
	from.x = scene.deck_card_buttons[0].get_global_rect().get_center().x
	var start = scroll.scroll_vertical
	await _swipe(from, Vector2(0, -425))
	_expect(absf(scroll.scroll_vertical - start - 425) <= 2, "Vertical swipe did not move with the finger")
	_expect(not scene.deck_preview_overlay.visible, "Scrolling opened a comparison")
	if scene.deck_preview_overlay.visible:
		scene._hide_deck_card_preview()
	await _swipe(from, Vector2(0, 425))
	_expect(absf(scroll.scroll_vertical - start) <= 2, "Downward swipe did not return to the same offset")
	scroll.scroll_vertical = 0
	await _settle()
	await _bar_drag()
	_expect(scroll.scroll_vertical > 0, "Scrollbar drag went the wrong way")
	scroll.scroll_vertical = 0
	await _settle()
	var first = scene.deck_card_buttons[0]
	await _gesture(first, "swipe")
	_expect(not scene.deck_preview_overlay.visible, "Swiping opened a card")
	if scene.deck_preview_overlay.visible:
		scene._hide_deck_card_preview()
	await _gesture(filters.types.attack, "cancel")
	_expect(filters.selected_type == null, "Cancel changed the filter")
	if filters.selected_type != null:
		filters.reset_button.pressed.emit()
		await _settle()
	await _tap(filters.types.attack)
	_expect(filters.selected_type == "attack", "Type filter missed")
	await _tap(filters.costs[1])
	_expect(filters.selected_cost == 1 and not scene.deck_card_buttons.is_empty(), "Cost filter missed")
	var buttons = scene.deck_card_buttons.duplicate()
	buttons[0].grab_focus()
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_expect(buttons[1].has_focus(), "D-pad failed to move across the row")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_expect(buttons[3].has_focus(), "D-pad failed to reach the next row")
	await _key(KEY_UP)
	await _key(KEY_LEFT)
	_expect(buttons[0].has_focus(), "Arrow keys did not return to the first card")
	for i in range(1, buttons.size()):
		await _key(KEY_TAB)
	var last = buttons.back()
	_expect(last.has_focus() and scroll.get_global_rect().grow(1).encloses(last.get_global_rect()), "Last filtered card hidden")
	await _pad(JOY_BUTTON_A)
	_expect(scene.deck_preview_overlay.visible, "Could not inspect last filtered card")
	await _resize(Vector2i(1280, 720))
	await _resize(Vector2i(390, 844))
	await _pad(JOY_BUTTON_B)
	_expect(filters.selected_type == "attack" and filters.selected_cost == 1, "Rotation reset filters")
	_expect(last.has_focus() and scroll.get_global_rect().grow(1).encloses(last.get_global_rect()), "Rotation lost the inspected card")
	await _tap(filters.costs[-1])
	_expect(scene.deck_card_buttons.is_empty() and scene.deck_overlay.visible, "Empty selection closed deck")
	await _tap(filters.reset_button)
	_expect(scene.deck_card_buttons.size() == scene.state.deck.size(), "Reset lost a card")

func _swipe(start: Vector2, delta: Vector2) -> void:
	await _touch(start, 0, true)
	await _pointer(start, true, InputEvent.DEVICE_ID_EMULATION)
	for fraction in [0.3, 0.6, 1.0]:
		var drag = InputEventScreenDrag.new()
		drag.index = 0
		drag.position = start + fraction * delta
		root.push_input(drag, true)
		await process_frame
	await _touch(start + delta, 0, false)
	await _pointer(start + delta, false, InputEvent.DEVICE_ID_EMULATION)
	await _settle()

func _bar_drag() -> void:
	var rect = scroll.get_v_scroll_bar().get_global_rect()
	var start = Vector2(rect.get_center().x, rect.position.y + 34)
	await _touch(start, 0, true)
	await _pointer(start, true, InputEvent.DEVICE_ID_EMULATION)
	var drag = InputEventScreenDrag.new()
	drag.position = start + Vector2(0, 90)
	drag.index = 0
	root.push_input(drag, true)
	var move = InputEventMouseMotion.new()
	move.device = InputEvent.DEVICE_ID_EMULATION
	move.position = drag.position
	move.relative = drag.position - start
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(move, true)
	await process_frame
	await _touch(drag.position, 0, false)
	await _pointer(drag.position, false, InputEvent.DEVICE_ID_EMULATION)
	await _settle()

func _mutations() -> void:
	var data = scene.director.data
	for mode in ["upgrade", "delete"]:
		await _resize(Vector2i(390, 844))
		# The only 3 EN attack is third in the unsorted deck.
		scene.state.deck = [data.get_card("skl_breath"), data.get_card("atk_strike"), data.get_card("atk_room_collapse"), data.get_card("def_defend")]
		var index = 2
		if mode == "delete":
			scene.director._open_card_delete("day", false)
		else:
			scene.director._open_card_upgrade("day", false)
		scene._refresh_ui()
		await _settle()
		var before = scene.state.deck.duplicate(true)
		await _tap(filters.types.attack)
		await _tap(filters.costs[3])
		var chosen = scene.deck_card_buttons[0]
		_expect(scene.deck_card_buttons.size() == 1 and scene.deck_card_visuals[0].name.text == before[index].name, "Unexpected card after filtering")
		await _tap(chosen)
		_expect(scene.deck_preview_visual.name.text == before[index].name, "Wrong card in comparison")
		await _gesture(scene.deck_preview_delete_button, "cancel")
		_expect(scene.deck_preview_overlay.visible and scene.state.deck == before, "Canceled " + mode + " committed")
		var accept = InputEventJoypadButton.new()
		accept.button_index = JOY_BUTTON_A
		var click = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		var enter = InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		var wide = Vector2i(1280, 720)
		# Return to the same pointer position before releasing the mouse.
		for test in [[accept, [wide]], [click, [Vector2i(390, 844), wide]], [enter, [Vector2i(540, 900)]]]:
			if not scene.deck_preview_overlay.visible:
				break
			await _hold_confirm(test[0], test[1])
			_expect(scene.deck_preview_overlay.visible and scene.state.deck == before, "Held %s committed %s after rotation" % [test[0].get_class(), mode])
		if not scene.deck_preview_overlay.visible:
			continue
		_expect(scene.deck_preview_visual.name.text == before[index].name, "Rotation switched comparison")
		await _tap(scene.deck_preview_delete_button)
		if mode == "delete":
			before.remove_at(index)
		else:
			before[index] = scene.director.data.upgrade_card(before[index])
		_expect(scene.state.deck == before and scene.state.phase == "day", "Wrong original card for " + mode)

func _hold_confirm(event: InputEvent, sizes_to_visit: Array) -> void:
	var confirm = scene.deck_preview_delete_button
	confirm.grab_focus()
	if event is InputEventMouseButton:
		event.position = confirm.get_global_rect().get_center()
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	for size in sizes_to_visit:
		await _resize(size)
	event.pressed = false
	root.push_input(event, true)
	await _settle()

func _piles() -> void:
	await _resize(Vector2i(390, 844))
	var game = scene.director
	var enemies = game.encounter_builder.build_battle_enemies_from_template("common", "tutorial_day1_basic")
	game._start_battle_with_enemies("common", enemies, "tutorial_day1_basic")
	var battle = scene.state.battle
	battle.draw_pile = [game.data.get_card("atk_heavy_strike"), game.data.get_card("atk_strike")]
	battle.discard_pile = [game.data.get_card("skl_breath")]
	battle.exhaust_pile = []
	scene._refresh_ui()
	await _settle()
	var before = battle.duplicate(true)
	var expected = {"draw": ["atk_strike", "atk_heavy_strike"], "discard": ["skl_breath"], "exhaust": []}
	for kind in expected:
		scene._on_battle_pile_button_pressed(kind)
		await _settle()
		var shown = scene.deck_card_buttons.map(func(button): return button.get_meta("deck_card").id)
		_expect(shown == expected[kind] and filters.visible == (not shown.is_empty()), "Wrong pile view for " + kind)
		if shown.is_empty():
			var empty = scene.deck_controller.list_layout.empty_label
			_expect(empty.visible and scroll.get_global_rect().encloses(empty.get_global_rect()), "Empty pile text clipped")
		else:
			await _tap(scene.deck_card_buttons[0])
			_expect(scene.deck_preview_overlay.visible and not scene.deck_preview_delete_button.visible, "Pile opened a stale confirmation")
			await _tap(scene.deck_preview_close_button)
		await _tap(scene.deck_close_button)
		_expect(not scene.deck_overlay.visible and scene.state.battle == before, "Pile changed battle on " + kind)

func _capture(label: String) -> void:
	var output = OS.get_environment("COGAME_ENEMY_QA_DIR")
	if not output.is_empty():
		var path = "deck-list-%s-%s.png" % [OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), label]
		_expect(root.get_texture().get_image().save_png(output.path_join(path)) == OK, "Deck screenshot missing")
