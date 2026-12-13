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
	scene.settings["text_scale"] = 1.3
	await _check_statuses(scene, pixel, false)
	await _check_costs(scene, pixel, false)
	root.size = Vector2i(540,900)
	DisplayServer.window_set_size(root.size)
	await process_frame
	await _check_statuses(scene, pixel, true)
	await _check_costs(scene, pixel, true)
	state.battle.hand = [scene.director.data.get_card("def_defend")]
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
	await _check_reserved_reward(scene, pixel)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("CARD_FORECAST_UI_OK")
	quit(0 if failures.is_empty() else 1)

func _check_statuses(scene, pixel: bool, portrait: bool) -> void:
	var game = scene.director
	game.debug_start_encounter_template("common_full_future_five")
	var battle = scene.state.battle
	battle.hand = [game.data.get_card("skl_all_breathe"), game.data.get_card("atk_heavy_strike"), game.data.get_card("rare_flash")]
	battle.energy = 3
	battle.active_powers = [game.data.get_card("pwr_record_wound")]
	battle.enemies[0].hp = 1
	battle.enemies[0].block = 0
	for i in range(1, battle.enemies.size()):
		battle.enemies[i].block = 3
	battle.enemies[1].statuses = {"weak": 1}
	game.select_enemy_target(0)
	game._sync_enemy_mirror_from_current()
	scene._refresh_ui()
	scene.tutorial_overlay.hide()
	var before = battle.duplicate(true)
	var mobile = pixel or portrait
	for index in [0, 1, 2]:
		if mobile:
			scene._toggle_mobile_battle_card_focus(index)
		else:
			scene.action_buttons[index].mouse_entered.emit()
		for frame in range(4):
			await process_frame
		var markers = scene.mobile_battle_enemy_visuals
		var first = markers[battle.enemies[0].slot_index].forecast
		var second = markers[battle.enemies[1].slot_index].forecast
		var hint = scene.action_hint_label.text
		if mobile:
			var regions = [scene.mobile_battle_card_buttons[index].get_global_rect()]
			if not portrait:
				regions.append(scene.landscape_battle_top_bar.get_global_rect())
			for visual in markers:
				var badge = visual.forecast
				if visual.intent.is_visible_in_tree():
					_expect(not visual.intent.get_global_rect().intersects(regions[0]), "Card obscures predicted intent")
				if not badge.is_visible_in_tree():
					continue
				var rect = badge.get_global_rect()
				_expect(scene.get_viewport_rect().encloses(rect), "Status marker clipped")
				for previous in regions:
					_expect(not previous.intersects(rect), "Overlapping preview for card %d: %s and %s" % [index, rect, previous])
				regions.append(rect)
		if index == 0:
			if mobile:
				_expect(second.text.contains("弱体 1→2") and first.text.contains("脆弱 0→2"), "Missing status-only change or power")
				for visual in markers:
					var badge = visual.forecast
					_expect(badge.is_visible_in_tree() and not badge.loss.visible, "Status marker missing or showing damage")
			else:
				_expect(hint.count("弱体") == 5 and hint.contains("脆弱 0→2") and hint.contains("弱体 1→2"), "Missing desktop group statuses")
		elif index == 1:
			if mobile:
				_expect(first.text.contains("撃破") and not first.text.contains("脆弱"), "Do not attach the follow-up to a defeated enemy")
				_expect(second.visible and second.text.contains("脆弱 0→2") and not second.loss.visible, "Show the actual recipient of the follow-up")
			else:
				_expect(hint.contains("撃破") and hint.contains("前中 脆弱 0→2"), "Missing desktop follow-up")
		elif mobile:
			for visual in markers:
				_expect(visual.forecast.is_visible_in_tree(), "Combined status marker missing")
			_expect(second.loss.visible and second.text.contains("弱体 1→2") and second.text.contains("防御 3→0"), "Missing combined HP, block or weak change")
		else:
			_expect(hint.contains("撃破") and hint.count("弱体") == 4 and hint.contains("防御 3→0"), "Missing combined group changes")
			_expect(hint.contains("\n後左"), "Desktop hint split a target between lines")
			_expect(scene.action_hint_label.get_visible_line_count() == scene.action_hint_label.get_line_count(), "Combined changes were cut off")
		var output = OS.get_environment("COGAME_ENEMY_QA_DIR")
		if not output.is_empty():
			var file = "status-%d-%d-%d.png" % [int(pixel), int(portrait), index]
			_expect(root.get_texture().get_image().save_png(output.path_join(file)) == OK, "Cannot capture statuses")
		if mobile:
			scene._toggle_mobile_battle_card_focus(index)
		else:
			scene.action_buttons[index].mouse_exited.emit()
		_expect(not second.visible and scene.card_forecast.enemy_hint.is_empty(), "Stale status after cancelling")
	_expect(battle == before, "Inspecting statuses must not change battle")

func _check_reserved_reward(scene, pixel: bool) -> void:
	var game = scene.director
	var state = scene.state
	var enemy = game.data.get_enemy("enm_small_shadow")
	game._start_battle_with_enemies("common", [game._make_enemy_state(enemy, 10, 0, "front", "center")])
	state.backflow_total_count = 12
	state.st = 90
	state.battle.hand = [game.data.get_card("mem_pressing_hand")]
	for i in range(4):
		game.battle_specials.queue_card_after_combat_effects(state.battle.hand[0])
	game.play_battle_card(0)
	_expect(state.phase == "card_reward" and state.pending_backflow_count == 2, "Winning card did not reserve two rolls")
	for bounds in [Vector2i(540, 900), Vector2i(1280, 720)]:
		root.size = bounds
		DisplayServer.window_set_size(bounds)
		scene._refresh_ui()
		scene.tutorial_overlay.hide()
		# Wait for the defeat effect to finish and a frame at the new size.
		await create_timer(0.75 if bounds.x < bounds.y else 0.2).timeout
		await RenderingServer.frame_post_draw
		var meter = scene.header_resource_values.backflow.value
		if pixel and bounds.x > bounds.y:
			meter = scene.landscape_action_hud.resource_values.backflow
		_expect(meter.is_visible_in_tree() and meter.text.contains("予約×2") and meter.tooltip_text.contains("次の戦闘"), "Missing reward reservation at %s" % bounds)
		_expect(scene.get_viewport_rect().encloses(meter.get_global_rect()) and meter.size.x >= meter.get_minimum_size().x, "Clipped reward reservation at %s" % bounds)
		var folder = OS.get_environment("COGAME_ENEMY_QA_DIR")
		if folder != "":
			var path = folder.path_join("reserved-%d-%d.png" % [int(pixel), bounds.x])
			_expect(root.get_texture().get_image().save_png(path) == OK, "Could not capture reservation")

func _check_costs(scene, pixel: bool, portrait: bool) -> void:
	var data = scene.director.data
	var state = scene.state
	var mobile = portrait or pixel
	var bar = scene.pixel_turn_forecast_bar if pixel and not portrait else scene.turn_forecast_bar
	var row = bar.card_row
	var enemy = data.get_enemy("enm_small_shadow")
	scene.director._start_battle_with_enemies("common", [scene.director._make_enemy_state(enemy, 10, 1, "front", "center")])
	state.battle.energy = 3
	state.st = 90
	state.hp = 1
	state.battle.draw_pile = [data.get_card("atk_strike"), data.get_card("curse_grit")]
	state.battle.hand = [data.get_card("skl_breath"), data.get_card("mem_pressing_hand"), data.get_card("def_defend")]
	state.battle.after_combat_effects = data.get_card("mem_closed_door").after_combat_effects
	scene._refresh_ui()
	scene.tutorial_overlay.hide()
	await process_frame
	_expect(bar.tooltip_text.contains("戦闘後") and bar.tooltip_text.contains("+18"), "Queued pressure missing from baseline")
	for i in range(3):
		if mobile:
			scene._toggle_mobile_battle_card_focus(i)
		else:
			scene.action_buttons[i].mouse_entered.emit()
		for frame in range(4):
			await process_frame
		_expect(row.is_visible_in_tree() and scene.get_viewport_rect().encloses(row.get_global_rect()), "Cost preview clipped on card %d" % i)
		match i:
			0:
				_expect(row.with_card.text.contains("引く札") and not row.with_card.text.contains("HP"), "An unknown draw must not promise survival")
			1:
				_expect(row.with_card.text.contains("勝利") and row.pressure.text == "90", "Winning card should still show immediate ST")
				_expect(bar.tooltip_text.contains("戦闘後") and bar.tooltip_text.contains("+42") and bar.tooltip_text.contains("MP-1"), "Missing total cost on the winning card")
				_expect(row.get("aftermath") != null and row.aftermath.is_visible_in_tree() and row.aftermath.text.contains("32") and row.aftermath.text.contains("予約1回"), "Missing ST and reservation on victory")
				_expect(bar.tooltip_text.contains("次の戦闘") and row.get_global_rect().encloses(row.aftermath.get_global_rect()), "Missing or clipped reservation hint")
			2:
				_expect(row.with_card.text.contains("HP") and not bar.tooltip_text.contains("MP-1"), "Reselection retained a stale cost")
		var folder = OS.get_environment("COGAME_ENEMY_QA_DIR")
		if folder != "":
			var path = folder.path_join("cost-%d-%d-%d.png" % [int(pixel), root.size.x, i])
			_expect(root.get_texture().get_image().save_png(path) == OK, "Could not capture cost preview")
		if mobile:
			scene._toggle_mobile_battle_card_focus(i)
		else:
			scene.action_buttons[i].mouse_exited.emit()
		_expect(bar.tooltip_text.contains("+18") and not bar.tooltip_text.contains("MP-1"), "Cancel must restore previously queued costs")
	state.battle.kind = "final"
	scene._refresh_ui()
	if mobile:
		scene._toggle_mobile_battle_card_focus(1)
	else:
		scene.action_buttons[1].mouse_entered.emit()
	await process_frame
	_expect(row.aftermath.text.contains("32") and not row.aftermath.text.contains("予約") and bar.tooltip_text.contains("最終戦"), "Final battle should count the threshold without a reservation")
	if mobile:
		scene._toggle_mobile_battle_card_focus(1)
	else:
		scene.action_buttons[1].mouse_exited.emit()
	state.battle.kind = "common"
	state.battle.after_combat_effects = []
	scene._refresh_ui()
	_expect(not bar.tooltip_text.contains("戦闘後"), "Stale cost when the queue is cleared")
	var shard = data.get_card("mem_mirror_shard")
	_expect(scene.card_forecast._target_label(shard, 0) == "前列", "Unmodified mirror must target the row")
	_expect(scene.card_forecast._target_label(data.upgrade_card(shard), 0) == "前列中央", "An upgraded single hit should name its actual target")
	state.day = 7
	state.st = 99
	state.battle.energy = 5
	state.battle.hand = [data.get_card("atk_three_slices")]
	state.battle.enemies[0].hp = 60
	state.battle.enemies[0].max_hp = 60
	scene.director._sync_enemy_mirror_from_current()
	state.battle.after_combat_effects = data.get_card("mem_pressing_hand").after_combat_effects
	scene._refresh_ui()
	for frame in range(4):
		await process_frame
	_expect(scene.get_viewport_rect().encloses(bar.get_global_rect()), "Turn preview clipped with queued cost at %s" % root.size)
	if mobile:
		scene._toggle_mobile_battle_card_focus(0)
	else:
		scene.action_buttons[0].mouse_entered.emit()
	for frame in range(4):
		await process_frame
	_expect(scene.get_viewport_rect().encloses(row.get_global_rect()), "Long cost preview clipped at %s" % root.size)
	_expect(row.without_caption.text.contains("危険") and row.without_caption.text.contains("目安") and row.with_card_caption.text.contains("危険"), "Both warning captions must be visible")
	_expect(bar.tooltip_text.count("危険") == 2 and row.aftermath.is_visible_in_tree(), "A double warning hid the memory cost or tooltip")
	var folder = OS.get_environment("COGAME_ENEMY_QA_DIR")
	if folder != "":
		var path = folder.path_join("cost-danger-%d-%d.png" % [int(pixel), root.size.x])
		_expect(root.get_texture().get_image().save_png(path) == OK, "Could not capture double warning")
	if mobile:
		scene._toggle_mobile_battle_card_focus(0)
	else:
		scene.action_buttons[0].mouse_exited.emit()
	state.day = 1
	state.battle.after_combat_effects = []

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
	var probe = scene.director.data.get_card("atk_expose")
	battle.hand[0] = probe
	_expect(scene.card_forecast._target_label(probe, 1) == "後列全体", "Back row attacks hit every rear enemy")
	for enemy in battle.enemies:
		if enemy.row == "back":
			enemy.alive = false
			enemy.hp = 0
	scene._refresh_ui()
	if pixel:
		scene._toggle_mobile_battle_card_focus(0)
	else:
		scene.action_buttons[0].mouse_entered.emit()
	var bar = scene.pixel_turn_forecast_bar if pixel else scene.turn_forecast_bar
	_expect(bar.card_row.target.text == "後列なし" and bar.card_row.damage.text == "0", "Missing rear row should be clear before spending EN")
	var upgraded = scene.director.data.upgrade_card(probe)
	_expect(scene.card_forecast._target_label(upgraded, 1).begins_with("前"), "Single-target upgrade should still reach the front")
	if pixel:
		scene._toggle_mobile_battle_card_focus(0)
	else:
		scene.action_buttons[0].mouse_exited.emit()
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
