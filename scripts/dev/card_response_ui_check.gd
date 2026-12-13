extends "res://scripts/dev/scripted_input_fixture.gd"

var failures = []
var scene
var mobile := false
var pixel := false

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Card response checks require an isolated test home")
		quit(1)
		return
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	pixel = scene._pixel_art_prototype_enabled()
	scene.settings.text_scale = 1.3
	scene.settings.reduced_motion = true
	scene._apply_accessibility_settings()
	for size in [Vector2i(1280, 720), Vector2i(390, 844)]:
		root.size = size
		DisplayServer.window_set_size(size)
		await _settle()
		mobile = pixel or size.x < size.y
		await _check_formation()
		await _check_next_turn_target()
		await _check_lethal()
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("CARD_RESPONSE_UI_OK")
	quit(0 if failures.is_empty() else 1)

func _settle() -> void:
	for frame in range(5):
		await process_frame

func _formation() -> void:
	var game = scene.director
	scene.state.reset(game.data.run_config, game.data.starting_deck(), 1, {}, true)
	scene.state.tutorial_hints_seen["battle_formation"] = true
	var template = "tutorial_day1_formation"
	game._start_battle_with_enemies("common", game.encounter_builder.build_battle_enemies_from_template("common", template), template)
	var battle = scene.state.battle
	battle.energy = 3
	battle.hand = []
	for id in ["atk_heavy_strike", "def_defend", "atk_nudge", "atk_three_slices"]:
		battle.hand.append(game.data.get_card(id))
	battle.enemies[0].hp = 9
	battle.enemies[1].hp = 9
	game._sync_enemy_mirror_from_current()
	game.select_enemy_target(1)
	scene._refresh_ui()
	scene.tutorial_overlay.hide()
	scene.backflow_alert_panel.hide()
	await _settle()

func _button(index: int) -> Button:
	var slot = scene.state.battle.enemies[index].slot_index
	if mobile:
		return scene.mobile_battle_enemy_buttons[slot]
	return scene.battle_enemy_slots.filter(func(item): return item.get_meta("slot_index") == slot).front()

func _label(index: int) -> String:
	if not mobile:
		return _button(index).text.trim_prefix("▶ ")
	var slot = scene.state.battle.enemies[index].slot_index
	var label = scene.mobile_battle_enemy_visuals[slot].intent
	_expect(_button(index).get_global_rect().grow(1).encloses(label.get_global_rect()), "Intent outside button: " + label.text)
	return label.text

func _inspect(index: int, active: bool) -> void:
	if mobile:
		scene._toggle_mobile_battle_card_focus(index)
	elif active:
		scene.action_buttons[index].mouse_entered.emit()
	else:
		scene.action_buttons[index].mouse_exited.emit()
	await _settle()

func _press(point: Vector2, down: bool) -> void:
	var press = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = point
	press.pressed = down
	root.push_input(press, true)

func _check_formation() -> void:
	await _formation()
	var before = scene.state.battle.duplicate(true)
	var rng = scene.director.rng.state
	var original = [_label(0), _label(1), _label(2)]
	_expect(original[0].contains("防御 +8") and original[1].contains("攻撃 3"), "Check formation setup")
	await _inspect(0, true)
	_expect(_label(1).contains("被ダメ 3→0") and _button(1).tooltip_text.contains("撃破"), "Defeated enemy still attacking: " + _label(1))
	_expect(_label(0) == original[0] and _label(2) == original[2], "Unchanged enemies should keep their actions")
	_capture("kill")
	if mobile:
		var start = scene.mobile_battle_card_buttons[0].get_global_rect().get_center()
		_press(start, true)
		await process_frame
		for target in [0, 1]:
			var event = InputEventMouseMotion.new()
			event.position = _button(target).get_global_rect().get_center()
			event.relative = event.position - start
			event.button_mask = MOUSE_BUTTON_MASK_LEFT
			root.push_input(event, true)
			await _settle()
			_expect(scene.mobile_battle_drag_button_index == 0 and scene.mobile_battle_drag_active, "Cannot drag from expanded card")
			_expect(scene.mobile_battle_card_buttons[0].get_global_rect().get_center().distance_to(event.position) < 2.0, "Dragged card lost the pointer")
			_expect(_button(target).tooltip_text.contains("撃破") and _label(1-target) == original[1-target], "Drag target retained a stale response")
			start = event.position
		scene._cancel_mobile_battle_drag()
		_press(start, false)
	else:
		scene._cycle_battle_enemy_target(-1)
		await _settle()
		_expect(scene.state.battle.selected_enemy_index == 0 and _button(0).text.begins_with("▶ "), "Target marker did not move")
		_expect(_label(0).contains("被ダメ 1→0") and _label(1) == original[1], "Target cycle did not update the response")
		scene._cycle_battle_enemy_target(1)
		await _inspect(0, false)
	await _settle()
	_expect([_label(0), _label(1), _label(2)] == original, "Cancel left a stale response")
	await _inspect(1, true)
	_expect(_label(0).contains("防御 +8") and _label(0).contains("被ダメ 1→0") and _label(1).contains("被ダメ 3→0"), "Guard must preserve the other enemy effects")
	_expect(not _button(1).tooltip_text.contains("撃破") and _button(1).tooltip_text.contains("吸収 3"), "Block was confused with a kill")
	_capture("guard")
	await _inspect(1, false)
	await _inspect(2, true)
	_expect(_label(1).contains("被ダメ 3→2"), "Weak did not reduce the attack: " + _label(1))
	await _inspect(2, false)
	await _inspect(3, true)
	_expect([_label(0), _label(1), _label(2)] == original, "Random targeting exposed a simulated hit")
	await _inspect(3, false)
	_expect(scene.state.battle == before and scene.director.rng.state == rng, "Inspection changed battle or RNG")
	scene.state.battle.energy = 0
	scene._refresh_ui()
	await _inspect(0, true)
	_expect([_label(0), _label(1), _label(2)] == original, "Unavailable card displayed a response")
	await _inspect(0, false)

func _check_next_turn_target() -> void:
	await _formation()
	var battle = scene.state.battle
	var turn = battle.turn
	var strike = scene.director.data.get_card("atk_strike")
	battle.draw_pile = []
	for i in range(5):
		battle.draw_pile.append(strike.duplicate(true))
	var input = InputEventKey.new()
	input.keycode = KEY_T
	input.physical_keycode = KEY_T
	input.pressed = true
	root.push_input(input, true)
	await process_frame
	input.pressed = false
	root.push_input(input, true)
	await _settle()
	_expect(battle.turn == turn + 1 and battle.selected_enemy_index == 1, "Ending the turn moved the target behind the front row")
	_expect(scene._battle_card_unavailable_reason(strike).is_empty(), "The new hand cannot hit the selected enemy")
	if not mobile:
		_expect(_button(1).text.begins_with("▶ "), "The selected enemy marker moved after the turn")
	await _inspect(0, true)
	_capture("retained")
	await _inspect(0, false)
	# Leave keyboard navigation before the next pointer-based inspection.
	var motion = InputEventMouseMotion.new()
	motion.position = Vector2.ZERO
	motion.relative = Vector2(10, 1)
	root.push_input(motion, true)
	await _settle()
	_expect(not scene.input_mode_manager.uses_focus_navigation(), "Pointer did not take over from the keyboard")

func _check_lethal() -> void:
	await _formation()
	scene.state.hp = 1
	scene._refresh_ui()
	await _settle()
	_expect(_label(1).contains("行動前に終了"), "Second action should be skipped before Guard")
	await _inspect(1, true)
	_expect(_label(1).contains("使用後") and _label(1).contains("攻撃 3"), "Surviving the first attack did not reveal the next")
	await _inspect(1, false)
	_expect(_label(1).contains("行動前に終了"), "Skipped action was not restored")

func _capture(label: String) -> void:
	_expect(not scene.tutorial_overlay.visible, "Tutorial overlay obscured the comparison")
	if mobile:
		var card = scene.mobile_battle_card_buttons[scene.mobile_battle_selected_card_index].get_global_rect()
		_expect(scene.get_viewport_rect().encloses(card), "Expanded card leaves viewport")
		if scene._use_landscape_pixel_battle():
			_expect(not card.intersects(scene.landscape_battle_top_bar.get_global_rect()), "Card covers forecast bar")
			_expect(card.size.x > 200, "Card no longer enlarged")
		for enemy in scene.state.battle.enemies:
			var visual = scene.mobile_battle_enemy_visuals[enemy.slot_index]
			for node in [visual.intent, visual.hp_bar]:
				_expect(not card.intersects(node.get_global_rect()), "Selected card obscures enemy information")
	var path = OS.get_environment("COGAME_ENEMY_QA_DIR")
	if not path.is_empty():
		var file = "response-%d-%d-%s.png" % [int(pixel), root.size.x, label]
		_expect(root.get_texture().get_image().save_png(path.path_join(file)) == OK, "Cannot capture response")

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append("%s at %s" % [message, root.size])
