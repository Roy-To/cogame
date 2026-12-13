extends SceneTree

var failures = []
var scene
var cards = []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Reward interaction checks require an isolated test home")
		quit(1)
		return
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.settings.reduced_motion = true
	for id in ["atk_heavy_strike", "pwr_repeating_night", "skl_breath", "skl_row_screen", "atk_three_slices"]:
		cards.append(scene.director.data.get_card(id))
	for scale in [1.0, 1.3]:
		scene.settings.text_scale = scale
		_offer(3)
		await _resize(Vector2i(1280, 720))
		var original = _metrics()
		for bounds in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(540, 900), Vector2i(900, 1017)]:
			await _resize(bounds)
			for count in [3, 4, 5]:
				_offer(count)
				await _settle()
				_check_grid(bounds, count, scale)
		_offer(3)
		await _resize(Vector2i(1280, 720))
		_expect(original == _metrics(), "Landscape sizing wrong immediately after rotation at %s" % scale)
		scene._refresh_ui()
		await _settle()
		_expect(original == _metrics(), "Portrait sizing carried over to landscape at %s" % scale)
	await _check_focus()
	await _check_touch()
	await _check_actions()
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("PORTRAIT_REWARD_OK")
	quit(0 if failures.is_empty() else 1)

func _offer(count: int) -> void:
	scene.state.phase = "card_reward"
	scene.state.pending_card_choices = cards.slice(0, count)
	scene.state.pending_return_phase = "day"
	scene.state.pending_advance_node = false
	scene._refresh_ui()

func _metrics() -> Array:
	var visual = scene.action_card_visuals[0]
	return [visual.root.size, visual.name.get_theme_font_size("font_size"), visual.effect.get_theme_font_size("normal_font_size"),
			scene.action_buttons[3].custom_minimum_size, scene.action_buttons[3].get_theme_font_size("font_size"),
			scene.action_header_label.get_theme_font_size("font_size"), scene.action_hint_label.get_theme_font_size("font_size")]

func _check_grid(bounds: Vector2i, count: int, scale: float) -> void:
	var label = "%s, %d cards, %s" % [bounds, count, scale]
	var area = scene.get_viewport_rect()
	var pixels = bounds.x / area.size.x
	var skip = scene.action_buttons[count]
	var rect = skip.get_global_rect()
	var scroll = scene.action_scroll.get_global_rect().intersection(area).grow(1)
	_expect(scroll.encloses(rect) and rect.size.y * pixels >= 43.9, "Skip small or clipped at " + label)
	_expect(skip.get_theme_font_size("font_size") * pixels >= 13.4, "Skip text too small at " + label)
	_expect(scene.action_hint_label.get_theme_font_size("font_size") * pixels >= 10.5, "Hint text too small at " + label)
	for i in range(count):
		var visual = scene.action_card_reward_layout.portrait_grid.faces[i]
		var face = visual.root.get_global_rect()
		_expect(scroll.encloses(face) and not face.intersects(rect), "Face clipped at " + label)
		_expect(face.size.x * pixels >= minf(bounds.x * (0.34 if count <= 4 else 0.26), 155), "Face too small at " + label)
		_expect(visual.name.get_theme_font_size("font_size") * pixels >= 7.0, "Name too small at " + label)
		_expect(visual.name.get_line_count() == 1 and visual.name.text == cards[i].name, "Wrong name or wrapping at " + label)
		_expect(visual.type.get_line_count() == 1, "Target wrapped at " + label)
		_expect(visual.effect.get_content_height() <= visual.effect.size.y + 1, "Clipped rules for %s at %s" % [cards[i].name, label])
		_expect(visual.root.is_visible_in_tree() and face.grow(1).encloses(visual.effect.get_global_rect()), "Rules outside reward card at " + label)
	var output = OS.get_environment("COGAME_ENEMY_QA_DIR")
	if not output.is_empty() and count == 3:
		var path = "reward-grid-%s-%d-%d.png" % [OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), bounds.x, roundi(scale * 100)]
		_expect(root.get_texture().get_image().save_png(output.path_join(path)) == OK, "Reward screenshot missing")

func _check_focus() -> void:
	_offer(5)
	await _resize(Vector2i(390, 844))
	var before = scene.state.to_dict()
	var rng = scene.director.rng.state
	scene.action_buttons[0].grab_focus()
	for i in range(1, 6):
		await _key(KEY_TAB)
		var selected = scene.action_buttons[i]
		var bounds = scene.action_scroll.get_global_rect().intersection(scene.get_viewport_rect())
		_expect(selected.has_focus() and bounds.grow(1).encloses(selected.get_global_rect()), "Tab missed reward action %d" % i)
	await _pad(JOY_BUTTON_DPAD_UP)
	var last = scene.action_buttons[4]
	_expect(last.has_focus(), "Up from skip missed last card")
	await _key(KEY_ENTER)
	_expect(scene.card_reward_preview_choice == 4, "Last reward was not displayed")
	var point = scene.deck_preview_visual.effect.get_global_rect().get_center()
	await _pointer(point, true)
	_expect(scene.deck_preview_text_scroll_active, "Could not hold preview rules")
	for i in range(4):
		await _key(KEY_TAB)
		_expect(scene.deck_preview_close_button.has_focus() or scene.deck_preview_reward_button.has_focus(), "Tab escaped through held preview rules")
	await _pad(JOY_BUTTON_A)
	_expect(scene.card_reward_preview_choice == 4 and scene.state.to_dict() == before, "Accepted while scrolling a comparison")
	await _pointer(point, false)
	await _touch(point, 0, true)
	_expect(scene.deck_preview_text_scroll_active, "Touch did not start reading")
	await _touch(point, 1, true)
	await _touch(point, 1, false)
	_expect(scene.deck_preview_text_scroll_active, "Second finger released held preview")
	await _touch(point, 0, false)
	_expect(not scene.deck_preview_text_scroll_active, "Releasing the first finger did not finish reading")
	await _resize(Vector2i(1280, 720))
	await _resize(Vector2i(390, 844))
	await _pad(JOY_BUTTON_B)
	_expect(last.has_focus() and not scene.deck_preview_overlay.visible, "Lost fifth card when canceling after rotation")
	_expect(scene.state.to_dict() == before and scene.director.rng.state == rng, "Cancel changed the run")
	await _pad(JOY_BUTTON_A)
	await _resize(Vector2i(900, 1017))
	await _pad(JOY_BUTTON_A)
	_expect(scene.state.deck.size() == before.deck.size() + 1 and scene.state.deck.back().id == cards[4].id, "Rotating changed which card is acquired")

func _check_touch() -> void:
	_offer(3)
	await _resize(Vector2i(390, 844))
	var before = scene.state.to_dict()
	var rng = scene.director.rng.state
	await _gesture(scene.action_buttons[0], "swipe")
	_expect(not scene.deck_preview_overlay.visible, "Swipe opened a reward")
	if scene.deck_preview_overlay.visible:
		scene._hide_deck_card_preview()
	await _gesture(scene.action_buttons[3], "cancel")
	_expect(scene.state.phase == "card_reward", "Cancel skipped the rewards")
	if scene.state.phase != "card_reward":
		return
	await _gesture(scene.action_buttons[1], "tap")
	_expect(scene.card_reward_preview_choice == 1, "Tap after cancel did not open second card")
	for kind in ["cancel", "swipe", "rotate"]:
		await _gesture(scene.deck_preview_reward_button, kind)
		_expect(scene.card_reward_preview_choice == 1 and scene.deck_preview_overlay.visible, "Interrupted gesture acquired a card on " + kind)
		if scene.state.phase != "card_reward":
			return
	await _gesture(scene.deck_preview_close_button, "tap")
	_expect(not scene.deck_preview_overlay.visible and scene.state.to_dict() == before and scene.director.rng.state == rng, "Interrupted input changed the run")

# Web sends the finger event and emulates a click on the same button.
func _gesture(button: Button, kind: String) -> void:
	var point = button.get_global_rect().get_center()
	await _touch(point, 0, true)
	await _pointer(point, true, InputEvent.DEVICE_ID_EMULATION)
	if kind == "rotate":
		await _resize(Vector2i(1280, 720))
		await _resize(Vector2i(390, 844))
	elif kind == "swipe":
		var drag = InputEventScreenDrag.new()
		drag.index = 0
		drag.position = point + Vector2(50, 10)
		root.push_input(drag, true)
		await process_frame
	await _touch(point, 0, false, kind == "cancel")
	await _pointer(point, false, InputEvent.DEVICE_ID_EMULATION)
	await _settle()

func _check_actions() -> void:
	_offer(3)
	await _resize(Vector2i(390, 844))
	var before = scene.state.to_dict()
	var rng = scene.director.rng.state
	await _tap(scene.action_buttons[2])
	_expect(scene.card_reward_preview_choice == 2 and scene.deck_preview_overlay.visible, "Last card did not open comparison")
	await _resize(Vector2i(1280, 720))
	await _resize(Vector2i(390, 844))
	_expect(scene.card_reward_preview_choice == 2, "Rotation lost comparison")
	await _tap(scene.deck_preview_close_button)
	_expect(scene.state.to_dict() == before and scene.director.rng.state == rng, "Preview or rotation changed the run")
	await _tap(scene.action_buttons[1])
	await _tap(scene.deck_preview_reward_button)
	_expect(scene.state.deck.size() == before.deck.size() + 1 and scene.state.deck.back().id == cards[1].id, "Acquiring the second card failed")
	var after = scene.state.deck.duplicate(true)
	_offer(4)
	scene.state.pending_return_phase = "__boss_memory__"
	await _settle()
	await _tap(scene.action_buttons[4])
	_expect(scene.state.phase == "memory_choice" and scene.state.deck == after, "Skip failed or changed the deck")
	_expect(not scene.action_card_reward_layout.portrait_grid.visible, "Portrait grid stayed open during boss memory choice")
	for visual in scene.action_card_reward_layout.portrait_grid.faces:
		_expect(not visual.aspect.visible, "Reward art leaked onto a shared button")

func _settle() -> void:
	for frame in range(6):
		await process_frame

func _resize(bounds: Vector2i) -> void:
	root.size = bounds
	DisplayServer.window_set_size(bounds)
	await _settle()

func _tap(button: Button) -> void:
	var point = button.get_global_rect().get_center()
	await _pointer(point, true)
	await _pointer(point, false)
	await _settle()

func _pointer(point: Vector2, down: bool, device: int = 0) -> void:
	var click = InputEventMouseButton.new()
	click.device = device
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = down
	click.position = point
	root.push_input(click, true)
	await process_frame

func _touch(point: Vector2, index: int, down: bool, canceled: bool = false) -> void:
	var event = InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	event.canceled = canceled
	root.push_input(event, true)
	await process_frame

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
	for down in [true, false]:
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	await _settle()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
