extends "res://scripts/dev/scripted_input_fixture.gd"

const State = preload("res://scripts/core/run_state.gd")
const Director = preload("res://scripts/core/run_director.gd")

var failures = []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	scene.set_process(false)
	scene.debug_mode_enabled = false
	scene.settings.reduced_motion = true
	scene.session_active = true
	scene.title_overlay.hide()
	scene.game_root.show()
	var state = State.new()
	scene.state = state
	scene.director = Director.new()
	scene.director.setup(state, 92, false)
	scene.director.rng.seed = 120
	var data = scene.director.data
	state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	state.day = 3
	scene.director.debug_start_encounter_template("common_full_future_five")
	scene.director.select_enemy_target(0)
	var guard = data.get_card("def_defend")
	var attack = data.get_card("atk_strike")
	var locked = guard.duplicate(true)
	locked.locked = true
	state.battle.hand = [locked, guard, locked, attack, guard, guard, locked, guard, attack, guard]
	state.battle.energy = 3
	scene.settings["text_scale"] = 1.3
	scene._refresh_ui()
	scene.backflow_alert_panel.hide()
	await _settle()
	_expect(scene.battle_end_turn_button.is_visible_in_tree(), "Expected desktop controls")
	var cards = scene.action_buttons
	var before = state.battle.duplicate(true)
	for event in [KEY_SHIFT, KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT]:
		root.gui_release_focus()
		scene.input_mode_manager.mode = "pointer"
		if event == JOY_BUTTON_DPAD_RIGHT:
			await _pad(event)
		else:
			await _key(event)
		_expect(cards[1].has_focus(), "Desktop input %d failed to focus the first playable card (got %s)" % [event, root.gui_get_focus_owner()])
	var row = scene.turn_forecast_bar.card_row
	_expect(row.is_visible_in_tree() and row.title.text == guard.name, "Focused guard prediction missing")
	await _key(KEY_DOWN)
	_expect(cards[5].has_focus() or cards[7].has_focus(), "Down must skip a locked card in the next row")
	await _key(KEY_UP)
	_expect(cards[1].has_focus(), "Up must return to the nearest playable column")
	await _key(KEY_RIGHT)
	_expect(cards[3].has_focus() and row.title.text == attack.name, "Right must skip locked cards and update prediction")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_expect(cards[8].has_focus(), "D-pad Down must enter second row")
	_expect(scene.action_hint_label.text.contains("LB/RB 敵切替"), "Wrong battle instructions for controller")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_expect(cards[9].has_focus(), "Right must reach last card")
	_expect(scene.action_scroll.get_global_rect().encloses(cards[9].get_global_rect()), "Focused card %s clipped inside %s" % [cards[9].get_global_rect(), scene.action_scroll.get_global_rect()])
	var output = OS.get_environment("COGAME_DESKTOP_FOCUS_DIR")
	if not output.is_empty():
		_expect(root.get_texture().get_image().save_png(output.path_join("hand-second-row.png")) == OK, "Failed to capture hand")
	await _key(KEY_RIGHT)
	_expect(scene.battle_end_turn_button.has_focus(), "Right from the last card must reach end turn")
	await _pad(JOY_BUTTON_DPAD_LEFT)
	_expect(cards[9].has_focus(), "Left from end turn must return to hand")
	await _key(KEY_UP)
	_expect(cards[4].has_focus(), "Up must return to first row")
	_expect(scene.action_hint_label.text.contains("Q/E 敵切替") and not scene.action_hint_label.text.contains("クリック"), "Mouse instructions left on keyboard")
	await _key(KEY_LEFT)
	_expect(cards[3].has_focus(), "Left must return to attack")
	_expect(state.battle == before, "Moving between cards changed the battle")
	var motion = InputEventMouseMotion.new()
	motion.position = Vector2.ZERO
	motion.relative = Vector2(9, 1)
	root.push_input(motion, true)
	await _settle()
	_expect(not row.visible, "Mouse navigation left a keyboard forecast visible")
	await _key(KEY_SHIFT)
	_expect(cards[3].has_focus() and row.visible and row.title.text == attack.name, "Keyboard prediction not restored")
	var selected = state.battle.selected_enemy_index
	await _key(KEY_E)
	_expect(state.battle.selected_enemy_index != selected, "E did not change target")
	await _key(KEY_Q)
	_expect(state.battle.selected_enemy_index == selected and cards[3].has_focus(), "Q did not restore target or lost focus")
	await _pad(JOY_BUTTON_X)
	_expect(scene.deck_overlay.visible, "Pad X failed to open deck")
	await _key(KEY_T)
	await _pad(JOY_BUTTON_B)
	_expect(cards[3].has_focus() and state.battle.turn == before.turn, "Overlay interrupted hand or leaked turn")
	await _pad(JOY_BUTTON_A)
	_expect(state.battle.hand.size() == 9 and state.battle.energy == 2 and state.battle.played_this_turn == 1, "Pad A must play exactly once")
	_expect(cards[3].has_focus() and row.title.text == guard.name, "Prediction after card use must match the new slot")
	await _key(KEY_DOWN)
	_expect(cards[8].has_focus(), "Last remaining card must be reachable")
	await _key(KEY_ENTER)
	_expect(state.battle.hand.size() == 8 and state.battle.energy == 1 and state.battle.played_this_turn == 2, "Enter must play the last card exactly once")
	_expect(cards[1].has_focus() and scene.action_scroll.get_global_rect().encloses(cards[1].get_global_rect()), "Invalid hand slot kept focus or failed to scroll back")
	state.battle.hand = [guard, locked]
	scene._refresh_ui()
	await _settle()
	_expect(cards[0].has_focus(), "Locked card kept focus")
	await _key(KEY_ENTER)
	_expect(state.battle.hand.size() == 1 and state.battle.energy == 0 and state.battle.played_this_turn == 3, "Enter must play exactly once")
	_expect(scene.battle_end_turn_button.has_focus() and not row.visible, "No legal card must focus end turn and clear card preview")
	await _pad(JOY_BUTTON_A)
	_expect(state.battle.turn == before.turn + 1, "Pad A must end exactly one turn")
	_expect(root.gui_get_focus_owner() in cards, "New turn should return focus to playable cards")
	for pad in [false, true]:
		await _check_turn_shortcut(scene, guard, pad)
	state.battle.hand = []
	scene._refresh_ui()
	await _settle()
	_expect(scene.battle_end_turn_button.has_focus() and not row.visible, "Empty hand must focus end turn")
	await _finish(scene)

func _check_turn_shortcut(scene, card: Dictionary, pad: bool) -> void:
	var state = scene.state
	state.hp = state.max_hp
	var battle = state.battle
	battle.hand = []
	battle.draw_pile = []
	for i in range(10):
		battle.hand.append(card.duplicate(true))
		battle.draw_pile.append(card.duplicate(true))
	var turn = battle.turn
	root.gui_release_focus()
	scene._refresh_ui()
	await _settle()
	if pad:
		await _pad(JOY_BUTTON_DPAD_DOWN)
	else:
		await _key(KEY_DOWN)
	_expect(scene.action_buttons[5].has_focus() and scene.action_scroll.scroll_vertical > 0, "Cannot select second row")
	if pad:
		await _pad(JOY_BUTTON_Y)
	else:
		await _key(KEY_T)
	_expect(battle.turn == turn + 1, "Turn shortcut should advance exactly once")
	_expect(scene.action_buttons[0].has_focus() and scene.action_scroll.scroll_vertical == 0, "New turn must focus the new first row")

func _key(code: Key) -> void:
	var event = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	await _press(event)

func _pad(code: JoyButton) -> void:
	var event = InputEventJoypadButton.new()
	event.button_index = code
	await _press(event)

func _press(event: InputEvent) -> void:
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event.pressed = false
	root.push_input(event, true)
	await _settle()

func _settle() -> void:
	await process_frame
	await process_frame

func _expect(success: bool, detail: String) -> void:
	if not success:
		failures.append(detail)

func _finish(scene) -> void:
	scene.director.delete_saved_run(92)
	# Let the enemy attack and turn transition sounds release their players.
	await create_timer(0.6).timeout
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.3).timeout
	for detail in failures:
		push_error(detail)
	if failures.is_empty():
		print("DESKTOP_FOCUS_OK")
	quit(0 if failures.is_empty() else 1)
