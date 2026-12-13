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
	scene.set_process(false) # Freeze the play clock so the entire run snapshot is comparable.
	scene.session_active = true
	scene.title_overlay.hide()
	scene.game_root.show()
	scene.state = State.new()
	scene.director = Director.new()
	scene.director.setup(scene.state, 95, false)
	var data = scene.director.data
	var card = data.get_card("skl_breath")
	var upgraded = data.upgrade_card(card)
	var power = data.get_card("pwr_steady_breath")
	scene.state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	scene.state.deck = [card, upgraded, power, data.get_card("atk_strike"), data.get_card("atk_guarded_step")]
	scene.state.phase = "card_reward"
	scene.state.pending_card_choices = [card, power, data.get_card("atk_scratch_all")]
	scene.settings["text_scale"] = 1.3
	scene._refresh_ui()
	# Compare the normal preview before and after in the same orientation.
	root.size = Vector2i(540, 900)
	DisplayServer.window_set_size(root.size)
	await process_frame
	scene._show_deck_overlay()
	scene.deck_card_buttons[0].pressed.emit()
	var original = []
	for item in [scene.deck_preview_card, scene.deck_preview_close_button, scene.deck_preview_reward_button]:
		original.append(item.get_global_rect())
	scene.deck_preview_close_button.pressed.emit()
	scene._hide_deck_overlay()
	var before = scene.state.to_dict()
	var rng = scene.director.rng.state
	scene._show_card_reward_preview(0)
	var panel = scene.deck_controller.get("reward_fit")
	if panel == null:
		push_error("Card reward comparison missing")
		quit(1)
		return
	await process_frame
	_expect(panel.is_visible_in_tree(), "No reward comparison")
	_expect(panel.copies.text == "2 → 3 枚" and panel.upgraded.text.contains("1枚"), "Upgraded copy must count toward the same card")
	_expect(panel.kind.text == "2 → 3 枚" and panel.cost.text == "5 → 6 枚", "Wrong type or EN counts")
	_expect(panel.hint.text.contains(power.name), "Missing owned power link")
	for bounds in [Vector2i(1280, 720), Vector2i(540, 900)]:
		root.size = bounds
		DisplayServer.window_set_size(bounds)
		await process_frame
		await process_frame
		var rect = Rect2(panel.global_position, panel.size * panel.scale)
		_expect(scene.get_viewport_rect().encloses(rect), "Reward fit outside viewport %s" % bounds)
		for item in [scene.deck_preview_card, scene.deck_preview_close_button, scene.deck_preview_reward_button]:
			_expect(not rect.intersects(item.get_global_rect()), "Reward fit overlaps card or action at %s" % bounds)
		var output = OS.get_environment("COGAME_REWARD_FIT_DIR")
		if not output.is_empty():
			var error = root.get_texture().get_image().save_png(output.path_join("reward-%s-%d.png" % [OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), bounds.x]))
			_expect(error == OK, "Failed to save reward screenshot")
	scene.deck_preview_close_button.pressed.emit()
	scene._show_card_reward_preview(1)
	_expect(panel.hint.text.contains("2枚"), "Power scope must exclude attacks that also block")
	scene.deck_preview_close_button.pressed.emit()
	scene._show_card_reward_preview(2)
	_expect(panel.copies.text == "0 → 1 枚" and not panel.hint.text.contains(power.name), "Previous card's data leaked")
	_expect(panel.hint.text.contains("1 EN以下") and panel.hint.text.contains("5枚"), "Cost budget should reflect current energy and prices")
	var repeat = data.get_card("pwr_repeating_night")
	panel.compare(repeat, [data.upgrade_card(repeat)], "パワー", 3)
	_expect(panel.hint.text.contains("重ねて") and panel.copies.text == "1 → 2 枚", "Duplicate unique power warning missing")
	panel.compare(repeat, [card, power, data.get_card("mem_morning_breath")], "パワー", 3)
	_expect(panel.hint.text.contains("1枚"), "Repeat only applies to one-cost attacks and skills")
	scene.deck_preview_close_button.pressed.emit()
	_expect(scene.state.to_dict() == before and scene.director.rng.state == rng, "Reward preview changed run state or RNG")
	scene._show_deck_overlay()
	scene.deck_card_buttons[0].pressed.emit()
	_expect(not panel.is_visible_in_tree() and not scene.deck_preview_reward_button.visible, "Reward comparison leaked into ordinary deck")
	var restored = []
	for item in [scene.deck_preview_card, scene.deck_preview_close_button, scene.deck_preview_reward_button]:
		restored.append(item.get_global_rect())
	_expect(original == restored, "Ordinary deck card or buttons shifted after leaving rewards")
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("REWARD_FIT_OK")
	quit(0 if failures.is_empty() else 1)

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
