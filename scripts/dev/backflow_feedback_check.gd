extends "res://scripts/dev/card_input_fixture.gd"

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Backflow display checks require an isolated test home")
		quit(1)
		return
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.settings.text_scale = 1.3
	scene.settings.reduced_motion = true
	var data = scene.director.data
	scene.state.reset(data.run_config, data.starting_deck(), 2, {}, false, "normal")
	await _check_reserved_reward(scene, scene._pixel_art_prototype_enabled())
	await _check_timing(scene)
	await _check_resume(scene)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("BACKFLOW_FEEDBACK_OK")
	quit(0 if failures.is_empty() else 1)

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
	for bounds in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(540, 900), Vector2i(1280, 720)]:
		await _resize(bounds)
		scene._refresh_ui()
		await _settle()
		await RenderingServer.frame_post_draw
		var meter = scene.header_resource_values.backflow.value
		if pixel and bounds.x > bounds.y:
			meter = scene.landscape_action_hud.resource_values.backflow
		_expect(meter.is_visible_in_tree() and meter.text.contains("予約×2") and meter.tooltip_text.contains("次の戦闘"), "Missing reward reservation at %s" % bounds)
		_expect(scene.get_viewport_rect().encloses(meter.get_global_rect()) and meter.size.x >= meter.get_minimum_size().x, "Clipped reward reservation at %s" % bounds)
		if bounds.x < bounds.y:
			var pixels = bounds.x / scene.get_viewport_rect().size.x
			_expect(meter.get_theme_font_size("font_size") * pixels >= 13.5, "Tiny reservation at %s" % bounds)
			_expect(meter.text.contains("注意・あと1回で危険") and meter.text.contains("次戦"), "Need both risk and timing at %s" % bounds)
			var skip = scene.action_card_reward_layout.footer_row.get_child(0)
			_expect(scene.get_viewport_rect().encloses(skip.get_global_rect()) and skip.size.y * pixels >= 43.9, "Reservation pushed skip outside %s" % bounds)
		else:
			_expect(not meter.text.contains("\n"), "Portrait reservation layout persisted in landscape")
		var folder = OS.get_environment("COGAME_ENEMY_QA_DIR")
		if folder != "":
			var path = folder.path_join("reserved-%d-%d.png" % [int(pixel), bounds.x])
			_expect(root.get_texture().get_image().save_png(path) == OK, "Could not capture reservation")
	await _check_backflow_alert(scene, enemy)

func _check_backflow_alert(scene, enemy: Dictionary) -> void:
	var game = scene.director
	var state = scene.state
	var panel = scene.backflow_alert_panel
	var label = scene.backflow_alert_label
	state.day = 1
	var weights = game.data.backflow_events.day_weights
	var original = weights["1"]
	weights["1"] = {"vulnerable": 1}
	game._start_battle_with_enemies("common", [game._make_enemy_state(enemy, 40, 0, "front", "center")])
	scene._refresh_ui()
	_expect(state.pending_backflow_count == 0 and state.backflow_total_count == 14, "Resolution double-counted the reservation")
	_expect(not scene.header_resource_values.backflow.value.text.contains("予約"), "Stale reservation at battle start")
	_expect(panel.visible and label.text.contains("×2") and label.text.contains("脆弱 +4"), "Both reserved rolls must be visible")
	for kind in ["mp_leak", "weak", "sedate", "vulnerable", "combat_curse"]:
		weights["1"] = {kind: 1}
		game.enqueue_backflow_roll()
	scene._refresh_ui()
	for part in ["×5", "MP -1", "弱体 +2", "次ターン", "脆弱 +2", "呪い"]:
		_expect(label.text.contains(part), "Missing simultaneous backflow effect " + part)
	await _check_alert_size(scene, Vector2i(320, 568))
	game.enqueue_backflow_roll()
	weights["1"] = original
	scene._refresh_ui()
	_expect(label.text == "逆流発生\n" + state.last_backflow_result and label.text.contains("捨て札"), "Single curse result changed")
	var serial = state.backflow_trigger_serial
	var rng = game.rng.state
	for bounds in [Vector2i(390, 844), Vector2i(1280, 720), Vector2i(320, 568)]:
		await _check_alert_size(scene, bounds)
	_expect(state.backflow_trigger_serial == serial and game.rng.state == rng, "Rotation caused a new roll")
	await create_timer(2.1).timeout
	scene._refresh_ui()
	_expect(not panel.visible, "Resolved notification returned without a new roll")

func _check_alert_size(scene, bounds: Vector2i) -> void:
	await _resize(bounds)
	var label = scene.backflow_alert_label
	var panel = scene.backflow_alert_panel
	var pixels = bounds.x / scene.get_viewport_rect().size.x
	_expect(panel.is_visible_in_tree() and panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Missing or blocking alert at %s" % bounds)
	_expect(label.get_theme_font_size("font_size") * pixels >= 16.5, "Tiny alert at %s" % bounds)
	_expect(scene.get_viewport_rect().encloses(panel.get_global_rect()) and label.get_visible_line_count() == label.get_line_count(), "Clipped alert at %s" % bounds)
	if bounds.x > bounds.y:
		_expect(label.get_theme_font_size("font_size") == roundi(24 * scene.settings.text_scale), "Landscape alert font not restored")

func _check_timing(scene) -> void:
	var game = scene.director
	var state = scene.state
	var label = scene.backflow_alert_label
	var enemy = game.data.get_enemy("enm_small_shadow")
	game._start_battle_with_enemies("common", [game._make_enemy_state(enemy, 40, 0, "front", "center")])
	state.st = 99
	state.hp = 70
	state.battle.energy = 1
	game.data.backflow_events.day_weights["1"] = {"sedate": 1}
	game.end_battle_turn()
	scene._refresh_ui()
	_expect(state.battle.energy == state.energy - 1 and label.text.contains("このターン"), "Sedation is already applied to this turn")
	game.data.backflow_events.day_weights["1"] = {"mp_leak": 1}
	game.data.backflow_events.mp_leak_amount_by_day["1"] = [2]
	state.mp = 1
	game.enqueue_backflow_roll()
	scene._refresh_ui()
	_expect(state.mp == 0 and label.text.contains("MP -1"), "MP loss exceeded the actual decrease")
	game.enqueue_backflow_roll()
	scene._refresh_ui()
	_expect(label.text.contains("MP減少なし"), "Depleted MP cannot fall further")
	state.mp = 30

func _check_resume(scene) -> void:
	scene.settings.reduced_motion = false
	scene.settings.animation_speed = 1.0
	var game = scene.director
	var panel = scene.backflow_alert_panel
	game.enqueue_backflow_roll()
	scene._refresh_ui()
	var old_fade = scene.battle_feedback.backflow_fade
	old_fade.custom_step(1.6)
	game.enqueue_backflow_roll()
	scene._refresh_ui()
	_expect(not old_fade.is_valid() and panel.modulate.a == 1.0, "A previous fade can still hide a new notification")
	var slot = scene.selected_slot
	var serial = scene.state.backflow_trigger_serial
	scene._show_title_overlay()
	_expect(not panel.visible, "Old alert still visible on title")
	scene._start_slot_with_tutorial(slot, true, false)
	_expect(scene.state.phase == "battle" and scene.state.backflow_trigger_serial == serial and not panel.visible, "Loading replayed a past draw")
	game.enqueue_backflow_roll()
	scene._refresh_ui()
	_expect(not panel.visible, "Old director is still connected")
	scene.director.enqueue_backflow_roll()
	scene._refresh_ui()
	_expect(panel.visible and not scene.backflow_alert_label.text.contains("×") and scene.state.backflow_trigger_serial == serial + 1, "New draw did not notify exactly once")
