extends SceneTree

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")

func _init() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	_run_check.call_deferred(scene)

func _run_check(scene) -> void:
	# Use a portrait screen where the next-page button fits. The headless
	# default (64x64) exercises scroll-to-reveal instead of activation.
	root.size = Vector2i(320, 480)
	for _frame in range(3):
		await process_frame
	scene.session_active = true
	if scene.se_player != null:
		scene.se_player.queue_free()
		await process_frame
	scene.se_player = null
	scene.state = RunState.new()
	scene.director = RunDirector.new()
	scene.director.setup(scene.state, 91, false)
	scene.director.begin_new_run(true)
	scene.title_overlay.visible = false
	scene.game_root.visible = true
	scene.settings["repeat_run_assist"] = false
	scene.state.phase = "event"
	scene.state.current_event = {
		"id": "gamepad_ui_fixture",
		"title": "ゲームパッド確認",
		"text": "一頁目。\n二頁目。\n三頁目。\n四頁目。",
		"choices": [{"id": "a", "label": "選択A", "effects": []}]
	}
	scene._refresh_ui()
	var mode_event = InputEventJoypadButton.new()
	mode_event.button_index = JOY_BUTTON_DPAD_DOWN
	mode_event.pressed = true
	scene._input(mode_event)
	for _frame in range(2):
		await process_frame
	var focused = scene.get_viewport().gui_get_focus_owner()
	if focused == null or not focused.is_visible_in_tree():
		_fail("gamepad input did not focus a visible phase action")
		return
	if not scene.action_hint_label.text.contains("A 決定"):
		_fail("gamepad prompt was not shown")
		return
	var confirm = InputEventJoypadButton.new()
	confirm.button_index = JOY_BUTTON_A
	confirm.pressed = true
	scene._input(confirm)
	for _frame in range(2):
		await process_frame
	if scene.story_renderer.is_revealing():
		_fail("gamepad confirm did not reveal the current story page")
		return
	if not scene.game_scroll.get_global_rect().encloses(focused.get_global_rect()):
		_fail("the focused next-page button is not fully visible")
		return
	scene._input(confirm)
	await process_frame
	if not scene.story_paginator.has_previous():
		_fail("gamepad confirm did not activate the focused story action")
		return
	var cancel = InputEventJoypadButton.new()
	cancel.button_index = JOY_BUTTON_B
	cancel.pressed = true
	scene._input(cancel)
	await process_frame
	if scene.story_paginator.has_previous():
		_fail("gamepad cancel did not return to the previous story page")
		return
	if not _check_overlay_input(scene, cancel):
		return
	print("GAMEPAD_UI_OK")
	scene.director = null
	scene.state = null
	scene.queue_free()
	for _frame in range(3):
		await process_frame
	quit(0)

func _check_overlay_input(scene, cancel: InputEvent) -> bool:
	scene.state.reset(scene.director.data.run_config, scene.director.data.starting_deck(), 2, {})
	scene.state.day = 3
	scene.director.rng.seed = 420
	scene.director.debug_start_encounter_template("common_full_future_five")
	scene._refresh_ui()
	var end_turn = InputEventJoypadButton.new()
	end_turn.button_index = JOY_BUTTON_Y
	end_turn.pressed = true
	var next_target = InputEventKey.new()
	next_target.physical_keycode = KEY_E
	next_target.pressed = true
	var initial = scene.state.battle.duplicate(true)
	for overlay in [scene.config_overlay, scene.deck_overlay, scene.relic_detail_overlay, scene.tutorial_overlay]:
		overlay.visible = true
		scene._input(next_target)
		scene._input(end_turn)
		if scene.state.battle != initial:
			_fail("Battle input passed through %s" % overlay.get_path())
			return false
		overlay.visible = false
	scene._show_deck_overlay()
	scene._input(cancel)
	if scene.deck_overlay.visible:
		_fail("Cancel did not close the deck")
		return false
	scene._input(next_target)
	if scene.state.battle.selected_enemy_index == initial.selected_enemy_index:
		_fail("Enemy selection did not resume after closing the overlay")
		return false
	return true

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
