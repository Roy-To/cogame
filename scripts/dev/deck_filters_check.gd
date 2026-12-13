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
	var data = scene.director.data
	var state = scene.state
	state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	state.phase = "day"
	state.deck = [
		data.get_card("curse_grit"), data.get_card("skl_breath"), data.get_card("atk_scratch_all"),
		data.get_card("mem_morning_breath"), data.get_card("atk_strike"), data.get_card("pwr_waking"),
		data.upgrade_card(data.get_card("skl_recycle"))
	]
	scene.settings["text_scale"] = 1.3
	scene._refresh_ui()
	var before = state.to_dict()
	var rng = scene.director.rng.state
	scene._show_deck_overlay()
	for button in scene.deck_card_buttons:
		_expect(button.tooltip_text == scene._card_tooltip(button.get_meta("deck_card")), "Deck inspection must not evaluate hand EN or targets")
	var filters = scene.deck_controller.get("filters")
	if filters == null:
		push_error("Missing deck filters")
		quit(1)
		return
	_expect(filters.types.attack.text.contains("2枚") and filters.costs[1].text.contains("3枚"), "Incorrect composition")
	_expect(filters.costs[0].text.contains("1枚") and filters.costs[-1].text.contains("X"), "Missing upgraded or X cost")
	filters.types.attack.pressed.emit()
	_expect(scene.deck_card_buttons.size() == 2 and filters.types.attack.button_pressed, "Type filter failed")
	for bounds in [Vector2i(1280, 720), Vector2i(540, 900)]:
		root.size = bounds
		DisplayServer.window_set_size(bounds)
		await process_frame
		await process_frame
		await process_frame
		var scroll = scene.deck_canvas.get_parent()
		for button in filters.types.values() + filters.costs.values() + [filters.reset_button]:
			_expect(scene.get_viewport_rect().encloses(button.get_global_rect()), "Filter outside viewport %s" % bounds)
			_expect(not scroll.get_global_rect().intersects(button.get_global_rect()), "Filter overlaps deck %s" % bounds)
		var output = OS.get_environment("COGAME_DECK_FILTERS_DIR")
		if not output.is_empty():
			var path = output.path_join("deck-%s-%d.png" % [OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), bounds.x])
			_expect(root.get_texture().get_image().save_png(path) == OK, "Failed to save deck screenshot")
	filters.costs[1].pressed.emit()
	_expect(_ids(scene) == ["atk_strike"], "Filters must intersect")
	filters.costs[0].pressed.emit()
	_expect(_ids(scene).is_empty() and scene.deck_overlay.visible, "No-match filter must keep overlay open")
	filters.types.attack.pressed.emit()
	_expect(_ids(scene).size() == 1 and _ids(scene)[0].begins_with("skl_recycle"), "Toggling type must preserve cost")
	filters.reset_button.pressed.emit()
	_expect(scene.deck_card_buttons.size() == state.deck.size(), "Reset must restore cards")
	filters.types.memory.pressed.emit()
	scene.deck_close_button.pressed.emit()
	_expect(state.to_dict() == before and scene.director.rng.state == rng, "Browsing changed state or RNG")
	scene.director._open_card_upgrade("day", false)
	scene._refresh_ui()
	_expect(scene.deck_card_buttons.size() == state.pending_upgrade_choices.size(), "Filters persisted into upgrade")
	filters.types.attack.pressed.emit()
	filters.costs[1].pressed.emit()
	scene.deck_card_buttons[0].pressed.emit()
	scene.deck_preview_delete_button.pressed.emit()
	_expect(state.deck[4].get("upgraded", false) and state.phase == "day", "Filtered upgrade used wrong index")
	scene.director._open_card_delete("day", false)
	scene._refresh_ui()
	filters.types.power.pressed.emit()
	var expected = state.deck.duplicate(true)
	expected.remove_at(5)
	scene.deck_card_buttons[0].pressed.emit()
	scene.deck_preview_delete_button.pressed.emit()
	_expect(state.deck == expected and state.phase == "day", "Filtered removal used wrong index")
	state.phase = "battle"
	state.battle = {"draw_pile": [state.deck[2], state.deck[4]], "discard_pile": []}
	scene._on_battle_pile_button_pressed("draw")
	_expect(_ids(scene) == ["atk_strike", "atk_scratch_all"] and filters.costs.keys() == [1, 2], "Draw order exposed")
	filters.costs[2].pressed.emit()
	_expect(_ids(scene) == ["atk_scratch_all"] and state.battle.draw_pile.size() == 2, "Filtering mutated pile")
	scene._on_battle_pile_button_pressed("discard")
	_expect(not filters.visible and _ids(scene).is_empty(), "Empty pile retained filters")
	scene.director.delete_saved_run(94)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("DECK_FILTERS_OK")
	quit(0 if failures.is_empty() else 1)

func _ids(scene) -> Array:
	return scene.deck_card_buttons.map(func(button): return button.get_meta("deck_card").id)

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
