extends SceneTree

var failures := []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	await process_frame
	var bar = scene.pixel_turn_forecast_bar if scene._use_landscape_pixel_battle() else scene.turn_forecast_bar
	var row = bar.get("card_row")
	if row == null:
		push_error("Missing card forecast")
		quit(1)
		return
	var state = scene.state
	state.reset(scene.director.data.run_config, scene.director.data.starting_deck(), 2, {}, false, "normal")
	state.day = 1
	var enemy_data = scene.director.data.get_enemy("enm_small_shadow")
	scene.director._start_battle_with_enemies("common", [scene.director._make_enemy_state(enemy_data, 50, 1, "front", "center")])
	state.battle.enemy_attack_multiplier = 1.0
	state.hp = 5
	state.st = 97
	state.battle.energy = 3
	state.battle.hand = [scene.director.data.get_card("def_defend"), scene.director.data.get_card("atk_strike")]
	scene._refresh_ui()
	await process_frame
	var before = state.battle.duplicate(true)
	var rng = scene.director.rng.state
	var pixel = scene._use_landscape_pixel_battle()
	if pixel:
		scene._toggle_mobile_battle_card_focus(0)
	else:
		scene.action_buttons[0].mouse_entered.emit()
	await process_frame
	_expect(row.is_visible_in_tree() and row.block.text == "+5" and row.energy.text == "2", "Guard preview")
	_expect(row.without.text.contains("1回") and row.with_card.text.contains("99") and row.with_card.text.contains("HP4"), "Guard must avoid backflow and lethal damage")
	_expect(before == state.battle and rng == scene.director.rng.state and state.hp == 5 and state.st == 97, "Selection changed battle")
	if pixel:
		scene._toggle_mobile_battle_card_focus(0)
	else:
		scene.action_buttons[0].mouse_exited.emit()
	_expect(not row.visible and bar.hp.is_visible_in_tree(), "Cancel must restore turn forecast")
	if pixel:
		scene._toggle_mobile_battle_card_focus(0)
	var key = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_SHIFT
	scene._input(key)
	var buttons = scene.mobile_battle_card_buttons if pixel else scene.action_buttons
	buttons[1].grab_focus()
	await process_frame
	_expect(row.is_visible_in_tree() and int(row.damage.text) > 0, "Keyboard attack prediction")
	var pointer = InputEventMouseMotion.new()
	pointer.relative = Vector2(4, 4)
	scene._input(pointer)
	_expect(not row.visible, "Switching to mouse must clear stale keyboard prediction")
	scene._input(key)
	_expect(row.visible and int(row.damage.text) > 0, "Returning to keyboard must follow existing focus")
	await process_frame
	scene.get_viewport().gui_release_focus()
	await process_frame
	_expect(not row.visible, "Leaving keyboard focus must restore the forecast")
	buttons[1].grab_focus()
	scene.state.battle.energy = 0
	scene._refresh_ui()
	_expect(not row.visible or row.reason.is_visible_in_tree(), "Stale attack after EN change")
	scene._input(pointer)
	scene.tutorial_overlay.hide()
	if pixel:
		await process_frame
		var press = InputEventMouseButton.new()
		press.position = buttons[0].get_global_rect().get_center()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		scene.get_viewport().push_input(press, true)
		press.pressed = false
		scene.get_viewport().push_input(press, true)
		await process_frame
		_expect(scene.mobile_battle_selected_card_index == 0 and row.reason.is_visible_in_tree() and buttons[0].disabled and scene.mobile_battle_drag_button_index == -1, "Disabled card must explain itself without starting drag")
		if scene.mobile_battle_selected_card_index == 0:
			scene._toggle_mobile_battle_card_focus(0)
	scene.state.battle.energy = 3
	scene.settings["text_scale"] = 1.3
	root.size = Vector2i(540,900)
	DisplayServer.window_set_size(root.size)
	await process_frame
	scene._refresh_ui()
	scene._toggle_mobile_battle_card_focus(0)
	await process_frame
	await process_frame
	var portrait = scene.turn_forecast_bar.card_row
	_expect(portrait.is_visible_in_tree() and scene.get_viewport_rect().encloses(portrait.get_global_rect()), "Portrait preview clipped")
	scene._toggle_mobile_battle_card_focus(0)
	scene.director.debug_start_encounter_template("common_full_future_five")
	state.battle.hand = [scene.director.data.get_card("atk_strike")]
	state.battle.energy = 3
	for i in range(state.battle.enemies.size()):
		state.battle.enemies[i].block = i
	scene.director._sync_enemy_mirror_from_current()
	scene._refresh_ui()
	await process_frame
	await process_frame
	var original_target = state.battle.selected_enemy_index
	var previews = []
	scene._on_mobile_battle_card_drag_started(0)
	for button in scene.mobile_battle_enemy_buttons:
		if not button.visible:
			continue
		var index = button.get_meta("enemy_index")
		var enemy = state.battle.enemies[index]
		var point = button.get_global_rect().get_center()
		scene._update_mobile_battle_card_drag(point)
		if enemy.row == "front":
			_expect(portrait.metrics.visible and int(portrait.damage.text) == 6 - index, "Damage must follow the hovered enemy")
			previews.append(portrait.damage.text)
		else:
			_expect(portrait.reason.visible and not portrait.metrics.visible, "Protected target must show a reason")
	_expect(previews.size() == 3 and previews[0] != previews[1], "Expected three distinct front-row targets")
	_expect(original_target == state.battle.selected_enemy_index and state.battle.energy == 3, "Dragging changed the real target or EN")
	var turn = state.battle.turn
	scene.tutorial_overlay.hide()
	var end_turn = InputEventAction.new()
	end_turn.action = "game_end_turn"
	end_turn.pressed = true
	scene._input(end_turn)
	_expect(state.battle.get("turn") == turn, "Shortcut acted on a hand during dragging")
	scene._input(pointer)
	scene._finish_mobile_battle_card_drag(Vector2(-100, -100))
	_expect(not portrait.visible and state.battle.get("hand", []).size() == 1, "Cancel drag must restore the forecast")
	scene.state.phase = "day"
	scene._refresh_ui()
	_expect(not portrait.is_visible_in_tree(), "Preview leaked beyond battle")
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("CARD_FORECAST_UI_OK")
	quit(0 if failures.is_empty() else 1)

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
