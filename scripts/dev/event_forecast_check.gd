extends "res://scripts/dev/scripted_input_fixture.gd"

const Director = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")
const SLOT = 92
const DAY_RELICS = ["shop_rotten_ring", "shop_golden_watch"]

var scene
var failures = []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.session_active = true
	scene.title_overlay.hide()
	scene.game_root.show()
	scene.state = State.new()
	scene.director = Director.new()
	scene.director.setup(scene.state, SLOT, false)
	scene.settings["text_scale"] = 1.3
	scene.settings["reduced_motion"] = true
	for bounds in [Vector2i(1280, 720), Vector2i(540, 900)]:
		root.size = bounds
		DisplayServer.window_set_size(bounds)
		await process_frame
		_expect(scene._is_portrait_mock_view() == (bounds.x < bounds.y), "Expected a resizable window for screen QA")
		await _day()
		await _ambush()
		await _books()
		if not scene._is_portrait_mock_view() and not scene._pixel_art_prototype_enabled():
			await _mixed_input()
	_check_boundaries()
	scene.director.delete_saved_run(SLOT)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.3).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("EVENT_FORECAST_OK")
	quit(0 if failures.is_empty() else 1)

func _prepare(id: String, destination: String = "day") -> void:
	var state = scene.state
	var data = scene.director.data
	state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	state.day = 2
	state.mp = 18
	state.st = 97
	state.backflow_total_count = 14
	state.relics = DAY_RELICS.duplicate()
	if destination == "day":
		state.day_action_cancel_snapshot = state.to_dict()
	scene.director._open_event(data.get_event(id), destination, false)
	var before = state.to_dict()
	var rng = scene.director.rng.state
	scene._refresh_ui()
	_expect(state.to_dict() == before and scene.director.rng.state == rng, "Listing choices changed state or RNG")

func _day() -> void:
	_prepare("ev_loop2_nap_drip")
	var state = scene.state
	if not _mobile():
		await _settle()
		scene.input_mode_manager.mode = "keyboard"
		var before = state.to_dict()
		var rng = scene.director.rng.state
		var choices = _buttons()
		choices[1].grab_focus()
		await _settle()
		_expect(scene.desktop_event_choice_preview.panel.is_visible_in_tree(), "Keyboard inspection should show a preview")
		_expect(scene.get_viewport_rect().encloses(choices[1].get_global_rect()), "Focused event choice is offscreen")
		choices[2].grab_focus()
		await _settle()
		_expect(not scene.desktop_event_choice_preview.panel.visible and scene.event_choice_confirm_index == -1, "Return action retained the previous preview")
		_expect(scene.get_viewport_rect().encloses(choices[2].get_global_rect()), "Focused return action is offscreen")
		_expect(state.to_dict() == before and scene.director.rng.state == rng, "Keyboard inspection changed the event")
		scene.get_viewport().gui_release_focus()
		scene.input_mode_manager.mode = "pointer"
	await _inspect(1, ["耳を塞ぐ", "MP 18→29", "逆流値 97→5", "逆流予約 +1回", "注意→危険", "遅れたベル"], "day")
	# Later loops skip confirmation, so all consequences must also be on the button.
	state.loop_index = 3
	state.current_event["_seen_before"] = true
	scene.settings["repeat_run_assist"] = true
	scene._refresh_ui()
	var button = _buttons()[1]
	_expect(button.text.contains("MP 18→29") and not scene._event_choice_requires_confirmation(1), "Repeat preview missing")
	var desktop = not _mobile()
	if desktop:
		scene.input_mode_manager.mode = "keyboard"
		button.grab_focus()
	button.pressed.emit()
	_expect(state.mp == 29 and state.st == 5 and state.pending_backflow_count == 1 and state.backflow_total_count == 15, "Actual day outcome disagrees")
	if desktop:
		await _settle()
		_expect(state.phase == "day" and scene.game_scroll.get_global_rect().encloses(scene.action_panel_node.get_global_rect()), "Returning to day scrolled the choices away")
		scene.input_mode_manager.mode = "pointer"
		root.gui_release_focus()
	scene.settings["repeat_run_assist"] = false

func _ambush() -> void:
	_prepare("ev_night_receding_footsteps", "night_map")
	await _inspect(0, ["カードを拾って追う", "アラーム片", "不意打ち 50%"], "night")
	scene.state.relics.append("shop_small_compass")
	_expect(scene._build_phase_actions()[0].label.contains("不意打ちを回避"), "Compass missed")
	_prepare("ev_night_abandoned_station", "night_map")
	await _inspect(0, ["記録を持ち出す", "カード強化 1枚", "不意打ち 55%"], "upgrade", false)
	_expect(_buttons()[1].text.contains("MP 18→19"), "Day MP multiplier leaked into night")
	scene.state.deck = []
	_expect(scene._build_phase_actions()[0].label.contains("強化対象なし"), "Missing upgrade target not detected")

func _books() -> void:
	_prepare("ev_loop2_book_dayroom")
	var state = scene.state
	_expect(scene.current_actions[1].label.contains("0→1/2") and scene.current_actions[1].label.contains("MP 18→20"), "First reading incorrect")
	state.book_progress = {"book_key": 1, "book_sleep": 2, "book_mirror": 1}
	state.completed_books = ["book_sleep"]
	scene.observed_completed_books_initialized = false
	scene._refresh_ui()
	_expect(_buttons()[0].disabled and _buttons()[0].text.contains("読了済み"), "Read book selectable")
	await _inspect(1, ["鍵と境界", "1→2/2", "読了", "MP 18→35", "帰還の鍵", "境界の鍵栞"], "book")
	_expect(_buttons()[2].text.contains("MP 18→32"), "Mirror completion amount missing")
	if _mobile():
		_expect(_buttons()[3].is_visible_in_tree() and scene.get_viewport_rect().encloses(_buttons()[3].get_global_rect()), "Book cancellation clipped")
	_buttons()[1].pressed.emit()
	if _mobile():
		scene.mobile_event_choice_preview.execute_button.pressed.emit()
	_expect(state.mp == 35 and state.completed_books.has("book_key") and state.relics.has("book_key_bookmark"), "Book preview differs from execution")
	scene._hide_book_completion_alert(scene.book_completion_alert_generation)

func _mixed_input() -> void:
	scene.settings.reduced_motion = false
	scene.input_mode_manager.mode = "keyboard"
	_prepare("ev_night_receding_footsteps", "night_map")
	await _settle()
	var buttons = _buttons()
	var state = scene.state.to_dict()
	var rng = scene.director.rng.state
	var preview = scene.desktop_event_choice_preview
	_expect(scene.story_renderer.is_revealing() and buttons[0].has_focus(), "Missing keyboard reveal")
	scene._advance_story_reveal(10)
	await _settle()
	_expect(buttons[0].has_focus() and preview.panel.is_visible_in_tree() and preview.effect_label.text.contains("不意打ち 50%"), "No preview for focused button after automatic reveal")
	buttons[1].grab_focus()
	await _settle()
	_move_pointer(buttons[0].get_global_rect().get_center())
	await _settle()
	_expect(preview.panel.is_visible_in_tree() and preview.effect_label.text.contains("不意打ち 50%"), "Hover after keyboard navigation did not update preview")
	_expect(buttons[0].has_focus(), "Enter would select a different action from the preview")
	_expect(scene.event_choice_confirm_index == -1, "Desktop hover became a mobile confirmation")
	scene.title_button.grab_focus()
	_move_pointer(buttons[1].get_global_rect().get_center())
	await _settle()
	_expect(preview.panel.is_visible_in_tree() and buttons[1].has_focus(), "Enter would leave the game while inspecting a choice")
	_expect(scene.state.to_dict() == state and scene.director.rng.state == rng, "Switching inputs executed a choice")
	# Rotate without calling _refresh_ui on behalf of the application.
	scene.input_mode_manager.mode = "keyboard"
	await _rotate(Vector2i(540, 900))
	var touch = scene.mobile_adv_choice_buttons[0]
	_expect(not preview.panel.visible and touch.is_visible_in_tree() and touch.text.contains("不意打ち 50%"), "Rotating did not expose the current portrait choices")
	_expect(scene.mobile_adv_choice_buttons[1].has_focus(), "Rotation changed the selected action")
	scene.mobile_adv_choice_buttons[1].grab_focus()
	await _rotate(Vector2i(550, 900))
	_expect(scene.mobile_adv_choice_buttons[1].has_focus(), "Portrait resize changed the selected action")
	scene.input_mode_manager.mode = "pointer"
	touch.pressed.emit()
	await _settle()
	_expect(scene.mobile_event_choice_preview.panel.is_visible_in_tree() and scene.event_choice_confirm_index == 0, "Mobile confirmation missing after rotation")
	scene.input_mode_manager.mode = "keyboard"
	scene.mobile_event_choice_preview.back_button.grab_focus()
	await _rotate(Vector2i(1280, 720))
	_expect(scene.mobile_event_choice_preview.panel.is_visible_in_tree() and scene.mobile_event_choice_preview.back_button.has_focus(), "Resizing hid the back button")
	var key = InputEventKey.new()
	key.keycode = KEY_ENTER
	for pressed in [true, false]:
		key.pressed = pressed
		root.push_input(key, true)
		await process_frame
	await _settle()
	_expect(not scene.mobile_event_choice_preview.panel.visible and scene.event_choice_confirm_index == -1, "Back did not dismiss confirmation")
	_expect(buttons[0].is_visible_in_tree() and buttons[0].has_focus(), "Did not return to the same desktop action")
	scene.mobile_event_choice_preview.execute_button.pressed.emit()
	_expect(scene.state.to_dict() == state and scene.director.rng.state == rng, "Hidden confirmation resolved a choice")
	_move_pointer(Vector2.ZERO)
	scene.get_viewport().gui_release_focus()
	scene.settings.reduced_motion = true
	await _settle()

func _rotate(bounds: Vector2i) -> void:
	root.size = bounds
	DisplayServer.window_set_size(bounds)
	await _settle()
	await _settle()

func _check_boundaries() -> void:
	_prepare("ev_night_hallway", "night_map")
	scene.state.hp = 3
	_expect(scene._build_phase_actions()[0].label.contains("HP 3→0"), "Damage floor missing")
	_prepare("ev_night_bed", "night_map")
	scene.state.hp = 68
	_expect(scene._build_phase_actions()[0].label.contains("HP 68→70"), "Recovery cap missing")
	_prepare("ev_night_mirror", "night_map")
	var line = scene._build_phase_actions()[0].label
	_expect(line.contains("逆流値 97→34") and line.contains("歪み") and not line.contains("歪み +"), "Pressure or distortion display wrong")
	_prepare("ev_day4_same_corner")
	scene.state.st = 3
	scene.state.tutorial_mode = true
	var actions = scene._build_phase_actions()
	_expect(actions[0].label.contains("逆流予約 +1回") and not actions[0].label.contains("危険度"), "Tutorial or forced backflow incorrect")
	_expect(actions[1].label.contains("逆流値 3→0"), "Backflow floor missing")
	_prepare("ev_loop2_shop_record")
	_expect(scene.current_actions[0].label == "ショップへ", "Shop intro duplicated")

func _mobile() -> bool:
	return scene._is_portrait_mock_view() or scene._use_landscape_pixel_story()

func _buttons() -> Array:
	return scene.mobile_adv_choice_buttons if _mobile() else scene.action_buttons

func _inspect(index: int, expected: Array, prefix: String, shows_card: bool = true) -> void:
	await _settle()
	var before = scene.state.to_dict()
	var rng = scene.director.rng.state
	var button = _buttons()[index]
	if not _mobile():
		for i in range(scene.current_actions.size()):
			var choice = _buttons()[i].get_global_rect()
			_expect(scene.get_viewport_rect().encloses(choice) and scene.action_scroll.get_global_rect().encloses(choice), "Choice %d not fully visible at %s" % [i, choice])
		_expect(button.text.count("\n") == 1, "Choice should fit a title and detail line")
	_expect(button.is_visible_in_tree() and scene.get_viewport_rect().encloses(button.get_global_rect()), "Choice hidden")
	for token in expected:
		_expect(button.text.contains(token), "%s missing from %s button" % [token, prefix])
	_expect(not button.text.contains("TRUE") and not button.text.contains("run_"), "Spoiler on choice")
	_capture(prefix + "-choices")
	if _mobile():
		button.pressed.emit()
	else:
		_move_pointer(button.get_global_rect().position + Vector2(40, 20))
	await _settle()
	var preview = scene.mobile_event_choice_preview if _mobile() else scene.desktop_event_choice_preview
	_expect(preview.panel.is_visible_in_tree(), "No choice preview")
	if scene._is_portrait_mock_view():
		var pixels = float(root.size.x) / scene.get_viewport_rect().size.x
		_expect(preview.effect_label.get_theme_font_size("font_size") == roundi(roundi(13.0 / pixels) * 1.3), "Lost portrait preview text scale")
	else:
		_expect(preview.effect_label.get_theme_font_size("font_size") == roundi((18 if _mobile() else 16) * 1.3), "Lost preview text scale")
	for token in expected:
		_expect(preview.effect_label.text.contains(token), "%s missing from %s preview" % [token, prefix])
	_expect(preview.card_center.is_visible_in_tree() == shows_card, "Wrong reward card visibility")
	if _mobile():
		_expect(scene.get_viewport_rect().encloses(preview.execute_button.get_global_rect()), "Confirmation clipped")
	else:
		_expect(scene.get_viewport_rect().encloses(preview.panel.get_global_rect()), "Preview clipped")
		_expect(not preview.panel.get_global_rect().intersects(scene.action_scroll.get_global_rect()), "Preview covers choices")
		var pointer = root.get_mouse_position()
		if button.get_global_rect().has_point(pointer):
			_expect(not preview.panel.get_global_rect().has_point(pointer), "Preview hides the hovered choice")
		else:
			_expect(not preview.panel.get_global_rect().has_point(button.get_global_rect().position + Vector2(40, 20)), "Preview hides the choice title")
	_capture(prefix + "-preview")
	if _mobile():
		preview.back_button.pressed.emit()
	else:
		_move_pointer(Vector2.ZERO)
	await _settle()
	_expect(not preview.panel.visible, "Preview stuck after cancelling")
	_expect(scene.state.to_dict() == before and scene.director.rng.state == rng, "Event preview changed state or RNG")

func _move_pointer(point: Vector2) -> void:
	var event = InputEventMouseMotion.new()
	event.position = point
	event.relative = point - root.get_mouse_position()
	root.push_input(event, true)

func _capture(prefix: String) -> void:
	var output = OS.get_environment("COGAME_EVENT_FORECAST_DIR")
	if not output.is_empty():
		var path = "event-%s-%s-%d.png" % [prefix, OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), root.size.x]
		_expect(root.get_texture().get_image().save_png(output.path_join(path)) == OK, "Screenshot failed")

func _settle() -> void:
	await process_frame
	await process_frame

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append("%s (%s)" % [message, root.size])
