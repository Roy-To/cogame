extends SceneTree

const State = preload("res://scripts/core/run_state.gd")
const Director = preload("res://scripts/core/run_director.gd")

var failures = []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.title_overlay.hide()
	scene.game_root.show()
	scene.session_active = true
	scene.state = State.new()
	scene.director = Director.new()
	scene.director.setup(scene.state, 93, false)
	scene.state.reset(scene.director.data.run_config, scene.director.data.starting_deck(), 2, {})
	scene.director.debug_start_encounter_template("common_full_future_five")
	scene.state.battle.hand = [scene.director.data.get_card("def_defend")]
	scene.state.battle.energy = 3
	scene.state.st = 99
	scene.state.hp = 1
	scene._refresh_ui()
	await process_frame
	await process_frame
	var is_pixel = scene._use_landscape_pixel_battle()
	var bar = scene.get("pixel_turn_forecast_bar" if is_pixel else "turn_forecast_bar")
	var button = scene.mobile_battle_end_turn_button if is_pixel or scene._is_portrait_mock_view() else scene.battle_end_turn_button
	if bar == null or not bar.is_visible_in_tree():
		failures.append("Battle must show a turn-end preview")
	else:
		_expect(button.tooltip_text.contains("攻撃"), "End turn must explain the forecast")
		_expect(scene.get_viewport_rect().encloses(bar.get_global_rect()), "Forecast must fit inside viewport")
		_expect(not bar.get_global_rect().intersects(button.get_global_rect()), "Forecast overlaps end turn")
		_expect(bar.backflow.text.contains("1回") and bar.hp.text.contains("危険"), "Live battle must warn before ending")
		scene.state.st = 0
		scene.state.hp = scene.state.max_hp
		scene._execute_phase_command({"cmd": "battle_card", "arg": 0})
		scene._refresh_ui()
		_expect(int(bar.blocked.text) > 0 and not bar.backflow.text.contains("回"), "Playing Guard must refresh the bar")
		_expect(button.tooltip_text == bar.tooltip_text, "End turn must use the updated forecast")
		if is_pixel:
			var block = scene.mobile_battle_player_block_panel
			_expect(block.is_visible_in_tree() and block.size.x > 0, "Current Block must be visible after Guard")
			for neighbor in [scene.mobile_battle_draw_pile_button, scene.mobile_battle_energy_label, scene.mobile_battle_status_flow]:
				_expect(not block.get_global_rect().intersects(neighbor.get_global_rect()), "Block overlaps %s" % neighbor.name)
			_expect(not scene.mobile_battle_status_flow.get_global_rect().intersects(scene.mobile_battle_draw_pile_button.get_global_rect()), "Status row covers draw pile")
		var fixture = {
			"attack": 15, "blocked": 3, "hp_before": 12, "hp_after": 0, "lethal": true,
			"enemy_block": 5, "st_before": 98, "st_after": 4, "st_gain": 6, "rolls": 1,
			"uncertain": true, "carried": 2
		}
		bar.refresh(fixture)
		_expect(bar.heading.text.contains("目安"), "Random consequences must be marked")
		_expect(bar.hp.text.contains("0") and bar.hp.text.contains("危険"), "Lethal HP must be explicit")
		_expect(bar.attack.text == "15" and bar.blocked.text == "3", "Attack and absorption must be distinct")
		_expect(bar.enemy_block.text == "+5", "Enemy block gain must be visible")
		_expect(bar.backflow.text.contains("1回"), "Crossing the threshold must warn about a roll")
		_expect(bar.tooltip_text.contains("持ち越し") and bar.tooltip_text.contains("+6"), "Carry and EN contribution must be explained")
		fixture.merge({"attack": 0, "blocked": 0, "hp_after": 12, "lethal": false, "st_after": 98, "st_gain": 0, "rolls": 0, "uncertain": false}, true)
		bar.refresh(fixture)
		_expect(not bar.hp.text.contains("危険") and not bar.backflow.text.contains("回"), "Old warnings must clear")
		scene.settings["text_scale"] = 1.3
		scene.state.hp = 1
		scene.state.st = 99
		scene.state.battle.player_block = 0
		scene._refresh_ui()
		await process_frame
		for size in [Vector2i(540, 900), Vector2i(1280, 720)]:
			root.size = size
			DisplayServer.window_set_size(size)
			await process_frame
			scene._refresh_ui()
			await process_frame
			await process_frame
			var portrait = size.x < size.y
			_expect(scene._is_portrait_mock_view() == portrait, "Expected viewport %s" % size)
			var active_bar = scene.pixel_turn_forecast_bar if scene._use_landscape_pixel_battle() else scene.turn_forecast_bar
			_expect(active_bar.is_visible_in_tree() and scene.get_viewport_rect().encloses(active_bar.get_global_rect()), "Forecast clipped after resize to %s" % size)
			_expect(active_bar.hp.get_theme_font_size("font_size") == roundi((34 if portrait else 21) * 1.3), "Text scale lost on resize to %s" % size)
		scene.state.phase = "day"
		scene._refresh_ui()
		_expect(not bar.is_visible_in_tree(), "Forecast leaked out of combat")
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("TURN_FORECAST_UI_OK")
	quit(0 if failures.is_empty() else 1)

func _expect(valid: bool, message: String) -> void:
	if not valid:
		failures.append(message)
