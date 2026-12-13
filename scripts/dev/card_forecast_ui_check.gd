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
	var badge = scene.mobile_battle_enemy_visuals[1].forecast
	if pixel:
		_expect(badge.is_visible_in_tree() and badge.loss.visible, "Missing HP loss on the selected enemy")
	else:
		_expect(scene.action_hint_label.text.contains("前中 HP"), "Missing desktop target forecast")
	var pointer = InputEventMouseMotion.new()
	pointer.relative = Vector2(4, 4)
	scene._input(pointer)
	_expect(not badge.visible and not badge.loss.visible and scene.card_forecast.enemy_hint.is_empty(), "Stale enemy changes")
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
	await _check_group(scene, pixel)
	state.battle.hand = [scene.director.data.get_card("def_defend")]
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
		var marker = scene.mobile_battle_enemy_visuals[enemy.slot_index].forecast
		if enemy.row == "front":
			_expect(marker.visible and marker.loss.visible, "Drag must mark the correct slot")
			_expect(portrait.metrics.visible and int(portrait.damage.text) == 6 - index, "Damage must follow the hovered enemy")
			previews.append(portrait.damage.text)
		else:
			_expect(not marker.visible, "No preview on a blocked target")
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

func _check_group(scene, pixel: bool) -> void:
	scene.director.debug_start_encounter_template("common_full_future_five")
	scene.state.hp = scene.state.max_hp
	scene.state.st = 0
	var battle = scene.state.battle
	battle.hand = []
	for id in ["atk_scratch_all", "atk_strike", "def_defend", "atk_strike", "def_defend"]:
		battle.hand.append(scene.director.data.get_card(id))
	battle.energy = 3
	for i in range(battle.enemies.size()):
		var enemy = battle.enemies[i]
		enemy.hp = mini(enemy.max_hp, [5, 16, 16, 17, 12][i])
		enemy.block = [0, 3, 10, 0, 0][i]
	scene.director._sync_enemy_mirror_from_current()
	scene._refresh_ui()
	scene.tutorial_overlay.hide()
	var before = battle.duplicate(true)
	if pixel:
		scene._toggle_mobile_battle_card_focus(0)
	else:
		scene.action_buttons[0].mouse_entered.emit()
	for i in range(5):
		await process_frame
	if pixel:
		var markers = scene.mobile_battle_enemy_visuals
		_expect(markers[battle.enemies[0].slot_index].forecast.text.contains("撃破"), "Lethal hit not marked")
		var shield = markers[battle.enemies[2].slot_index].forecast
		_expect(shield.text.contains("防御 10→3") and not shield.loss.visible, "Fully blocked hit must only change defense")
		for visual in markers:
			_expect(visual.forecast.is_visible_in_tree() and scene.get_viewport_rect().encloses(visual.forecast.get_global_rect()), "Group attack missing a target")
	else:
		var hint = scene.action_hint_label.text
		_expect(hint.contains("撃破") and hint.contains("防御 10→3") and hint.contains("後左"), "Desktop multi-target preview incomplete")
	var folder = OS.get_environment("COGAME_ENEMY_QA_DIR")
	if folder != "":
		var path = folder.path_join("enemies-%d.png" % int(pixel))
		_expect(root.get_texture().get_image().save_png(path) == OK, "Could not capture group preview")
	if pixel:
		scene._toggle_mobile_battle_card_focus(0)
	else:
		scene.action_buttons[0].mouse_exited.emit()
	_expect(before == battle, "Preview changed the enemy formation")
	battle.hand[0] = scene.director.data.get_card("atk_three_slices")
	scene._refresh_ui()
	if pixel:
		scene._toggle_mobile_battle_card_focus(0)
		for visual in scene.mobile_battle_enemy_visuals:
			_expect(not visual.forecast.visible, "Random attack must not reveal specific victims")
		scene._toggle_mobile_battle_card_focus(0)
	else:
		scene.action_buttons[0].mouse_entered.emit()
		_expect(scene.action_hint_label.text.contains("ランダム"), "Random target estimate missing")
		scene.action_buttons[0].mouse_exited.emit()

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
