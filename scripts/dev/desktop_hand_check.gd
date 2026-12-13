extends "res://scripts/dev/scripted_input_fixture.gd"

const HAND = ["def_defend", "mem_pressing_hand", "atk_strike", "skl_breath", "atk_scratch_all"]
var scene
var failures := []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	# A focused CI window records playtime every frame. Keep the full-state
	# comparison deterministic while still dispatching real pointer input.
	scene.set_process(false)
	await _resize(Vector2i(1280, 720))
	scene.settings.reduced_motion = true
	_expect(not scene._use_landscape_pixel_battle(), "Expected regular desktop layout")
	for scale in [1.0, 1.3]:
		scene.settings.text_scale = scale
		await _battle(false)
		await _battle(true)
	await _long_preview()
	await _battle_statuses()
	await _resize(Vector2i(540, 900))
	_expect(scene.mobile_battle_panel.is_visible_in_tree() and not scene.action_panel_node.is_visible_in_tree(), "Desktop hand leaked into portrait")
	await _resize(Vector2i(1280, 720))
	_check_hand(5, "restored")
	_expect(scene.content_row.is_visible_in_tree() and scene.battle_stage_box.is_visible_in_tree(), "Battlefield missing after portrait")
	_expect(not scene.mobile_battle_panel.is_visible_in_tree(), "Portrait layout remained after returning to desktop")
	await _pointer_play()
	scene.director.debug_win_battle()
	scene._refresh_ui()
	await _settle()
	_expect(scene.state.phase == "card_reward" and scene.action_panel_node.get_parent() == scene.main_shell, "Reward did not restore the scrolling action panel")
	_expect(not scene.mobile_battle_panel.is_visible_in_tree(), "Portrait layout remained in rewards")
	_expect(scene.action_header_label.is_visible_in_tree() and not scene.battle_hand_right_rail.is_visible_in_tree(), "Stale battle controls after victory")
	await _rewards()
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("DESKTOP_HAND_OK")
	quit(0 if failures.is_empty() else 1)

func _resize(bounds: Vector2i) -> void:
	root.size = bounds
	DisplayServer.window_set_size(bounds)
	await _settle()
	scene._refresh_ui()
	await _settle()

func _rewards() -> void:
	var choices = scene.state.pending_card_choices
	_expect(choices.size() == 3, "Expected three standard reward cards")
	for i in range(scene.current_actions.size()):
		_reward_visible(i)
	_capture("reward")
	for bounds in [Vector2i(540, 900), Vector2i(1280, 720)]:
		root.size = bounds
		DisplayServer.window_set_size(bounds)
		await _settle()
		var columns = 2 if bounds.x < bounds.y else 3
		var grid = scene.action_card_reward_layout.portrait_grid if bounds.x < bounds.y else scene.action_card_reward_layout.card_grid
		_expect(grid.is_visible_in_tree() and grid.columns == columns, "Card rewards did not reflow at %s" % bounds)
	for i in range(scene.current_actions.size()):
		_reward_visible(i)
	_expect(scene.action_buttons[0].size.y >= 210, "Reward lost its card height after rotating")
	var extra = scene.director.data.get_card("def_defend")
	choices.append(extra)
	scene._refresh_ui()
	await _settle()
	scene.action_buttons[3].grab_focus()
	await _settle()
	_reward_visible(3)
	await _click(scene.action_buttons[3].get_global_rect().get_center())
	_expect(scene.deck_preview_overlay.visible and scene.state.phase == "card_reward", "Bonus card did not open for inspection")
	scene._hide_deck_card_preview()
	await _settle()
	_reward_visible(3)
	_capture("reward-bonus")

func _reward_visible(index: int) -> void:
	var rect = scene.action_buttons[index].get_global_rect()
	_expect(scene.game_scroll.get_global_rect().encloses(rect) and scene.action_scroll.get_global_rect().encloses(rect), "Reward %d out of view at %s" % [index, rect])

func _battle(group: bool) -> void:
	var data = scene.director.data
	var state = scene.state
	state.reset(data.run_config, data.starting_deck(), 2, {}, false, "normal")
	state.day = 2
	if group:
		scene.director.debug_start_encounter_template("common_full_future_five")
	else:
		var enemy = data.get_enemy("enm_small_shadow")
		scene.director._start_battle_with_enemies("common", [scene.director._make_enemy_state(enemy, 50, 1, "front", "center")])
	state.st = 80
	state.battle.energy = 3
	state.battle.hand = []
	for id in HAND:
		state.battle.hand.append(data.get_card(id))
	scene._refresh_ui()
	scene.tutorial_overlay.hide()
	scene.backflow_alert_panel.hide()
	scene.game_scroll.scroll_vertical = 0
	await _settle()
	var name = "%s-%d" % ["group" if group else "single", roundi(scene.settings.text_scale * 100)]
	_check_hand(5, name)
	var count = 0
	for button in scene.battle_enemy_slots:
		if button.is_visible_in_tree():
			count += 1
			_expect(not button.text.contains("buff:"), "Enemy intent missing a localized label")
			_expect(scene.game_scroll.get_global_rect().encloses(button.get_global_rect()), "%s clipped an enemy at %s in %s" % [name, button.get_global_rect(), scene.game_scroll.get_global_rect()])
	_expect(count == (5 if group else 1), "Missing enemy slots")
	_capture(name)
	var before = state.to_dict()
	await _move(scene.action_buttons[4].get_global_rect().get_center())
	_expect(scene.turn_forecast_bar.card_row.is_visible_in_tree(), "Hover should preview the last card")
	_expect(scene.battle_title_label.text == state.battle.hand[4].name and scene.battle_intent_label.text.contains(state.battle.hand[4].text), "Desktop inspection must show full card copy")
	_expect(scene.action_buttons[4].tooltip_text.is_empty(), "A second tooltip obscures the desktop hand")
	_check_hand(5, name + " hovered")
	_capture(name + "-preview")
	await _move(scene.action_buttons[1].get_global_rect().get_center())
	_expect(scene.battle_intent_label.text.contains("戦闘後 逆流値+24 MP-1"), "Missing memory cost in full card copy")
	_expect(scene.game_scroll.get_global_rect().encloses(scene.battle_intent_label.get_global_rect()), "Memory cost clipped in the details column")
	_capture(name + "-memory")
	var original_position = scene.action_buttons[0].global_position
	scene.game_scroll.scroll_vertical = 9999
	await _settle()
	_expect(scene.action_buttons[0].global_position.is_equal_approx(original_position), "Hand moved while reading battle details")
	_expect(state.to_dict() == before, "Inspection changed the run")
	scene.game_scroll.scroll_vertical = 0
	await _move(Vector2.ZERO)
	_expect(scene.battle_title_label.text.contains("ターン") and not scene.battle_intent_label.text.contains("MP-1"), "Desktop did not restore live battle details")

func _long_preview() -> void:
	var state = scene.state
	state.backflow_total_count = 14
	state.st = 99
	state.mp = 123
	state.battle.hand[1] = scene.director.data.upgrade_card(scene.director.data.get_card("mem_returning_key"))
	state.battle.after_combat_effects = scene.director.data.get_card("mem_pressing_hand").after_combat_effects
	scene._refresh_ui()
	await _settle()
	await _move(scene.action_buttons[1].get_global_rect().get_center())
	_check_hand(5, "threshold")
	_expect(scene.battle_intent_label.text.contains("次ターン") and scene.game_scroll.get_global_rect().encloses(scene.battle_intent_label.get_global_rect()), "Long upgraded card explanation clipped")
	_expect(scene.turn_forecast_bar.card_row.aftermath.is_visible_in_tree() and scene.turn_forecast_bar.card_row.without.text.contains("1回"), "Missing cost or threshold marker")
	_capture("threshold")
	await _move(Vector2.ZERO)
	state.battle.after_combat_effects = []
	state.st = 80

func _battle_statuses() -> void:
	var battle = scene.state.battle
	var initial_target = battle.selected_enemy_index
	battle.player_statuses = {"weak": 2, "vulnerable": 3, "sedate": 1}
	battle.player_buffs = {"offense": {"amount": 3}, "defense": {"amount": 2}, "next_turn_energy_add": {"amount": 2}, "damage_taken_mul": {"mul": 0.5}}
	scene.director.battle_effects.add_status("enemy", "vulnerable", 2)
	scene._refresh_ui()
	await _settle()
	_check_hand(5, "many statuses")
	var status = scene.battle_stage_enemy_status_label
	_expect(status.text.contains("脆弱:2") and status.text.contains("弱体:2") and status.text.contains("被ダメージ:0.50x"), "Selected enemy and player statuses must be visible together")
	_expect(scene.game_scroll.get_global_rect().encloses(status.get_global_rect()), "Selected enemy and player statuses clipped")
	_expect(scene.get_viewport_rect().encloses(scene.action_panel_node.get_global_rect()), "Status list pushed the hand off screen")
	_capture("status")
	scene._cycle_battle_enemy_target(1)
	await _settle()
	_expect(initial_target != battle.selected_enemy_index and not scene.battle_stage_enemy_status_label.text.contains("脆弱:2"), "Old target's vulnerability remained after cycling")
	battle.player_statuses = {}
	battle.player_buffs = {}
	scene._refresh_ui()
	await _settle()

func _check_hand(size: int, detail: String) -> void:
	var bounds = scene.get_viewport_rect()
	var grid = scene.action_scroll.get_global_rect()
	_expect(bounds.encloses(grid) and bounds.encloses(scene.turn_forecast_bar.get_global_rect()), detail + " clipped the hand or forecast")
	for i in range(size):
		var button = scene.action_buttons[i]
		var effect = scene.action_card_visuals[i].effect
		_expect(button.is_visible_in_tree() and grid.encloses(button.get_global_rect()) and grid.encloses(effect.get_global_rect()), "%s clipped card %d in %s" % [detail, i, grid])
		if i > 0:
			_expect(button.global_position.x > scene.action_buttons[i - 1].global_position.x, "Hand order changed after leaving a different screen")
	for button in [scene.battle_draw_pile_button, scene.battle_end_turn_button, scene.battle_discard_pile_button, scene.battle_exhaust_pile_button]:
		_expect(button.is_visible_in_tree() and bounds.encloses(button.get_global_rect()) and not button.get_global_rect().intersects(grid), detail + " hid a hand control")

func _pointer_play() -> void:
	var state = scene.state
	var turn = state.battle.turn
	await _click(scene.action_card_visuals[0].effect.get_global_rect().get_center())
	_expect(state.battle.hand.size() == 4 and state.battle.energy == 2, "A click on card text should play once")
	await _click(scene.battle_end_turn_button.get_global_rect().get_center())
	_expect(state.battle.get("turn") == turn + 1, "End turn button did not advance once")
	_check_hand(mini(state.battle.get("hand", []).size(), 5), "new turn")

func _move(point: Vector2) -> void:
	var event = InputEventMouseMotion.new()
	event.position = point
	event.relative = Vector2(5, 1)
	root.push_input(event, true)
	await _settle()

func _click(point: Vector2) -> void:
	await _move(point)
	var event = InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event.pressed = false
	root.push_input(event, true)
	await _settle()

func _settle() -> void:
	for frame in range(6):
		await process_frame

func _capture(label: String) -> void:
	var directory = OS.get_environment("COGAME_DESKTOP_HAND_DIR")
	if directory != "":
		_expect(root.get_texture().get_image().save_png(directory.path_join("hand-" + label + ".png")) == OK, "Capture failed")

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
