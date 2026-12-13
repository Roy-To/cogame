extends "res://scripts/dev/scripted_input_fixture.gd"

var failures := []
var scene
var pixel: bool

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await _settle()
	pixel = scene._pixel_art_prototype_enabled()
	scene.settings.reduced_motion = true
	scene.settings.text_scale = 1.3
	scene._apply_accessibility_settings()
	var original_fonts = []
	if pixel:
		await _resize(Vector2i(1280, 720))
		await _battle()
		original_fonts = _hand_fonts()
	var add = {"op": "card_add", "card_id": "curse_noise", "count": 1}
	var warning = scene.director._intent_text_for_action("add", {"intent": "debuff", "effects": [add]})
	_expect(warning.contains("ノイズ") and not warning.contains("curse_noise"), "Enemy intent exposed an internal card ID")
	for size in [Vector2i(390, 844), Vector2i(540, 900), Vector2i(900, 1017)]:
		await _resize(size)
		await _battle()
		await _inspect(size)
	await _resize(Vector2i(390, 844))
	await _outside_and_pad()
	await _mixed_input()
	await _touch_ownership()
	await _battle()
	await _play()
	await _rotate()
	if pixel:
		for count in [1, 10]:
			await _resize(Vector2i(390, 844))
			await _battle()
			scene.state.battle.hand.resize(count)
			scene._refresh_ui()
			await _settle()
			await _resize(Vector2i(1280, 720))
			scene._refresh_ui()
			await _settle()
			_expect(_hand_fonts() == original_fonts, "Portrait fonts survived rotation with %d cards: %s vs %s" % [count, _hand_fonts(), original_fonts])
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("PORTRAIT_HAND_OK")
	quit(0 if failures.is_empty() else 1)

func _settle() -> void:
	for i in range(6):
		await process_frame

func _resize(bounds: Vector2i) -> void:
	root.size = bounds
	DisplayServer.window_set_size(bounds)
	await _settle()

func _battle() -> void:
	var game = scene.director
	game.debug_start_encounter_template("common_full_future_five")
	var battle = scene.state.battle
	battle.hand = [game.data.get_card("atk_heavy_strike"), game.data.get_card("def_defend"), game.data.upgrade_card(game.data.get_card("mem_returning_key"))]
	while battle.hand.size() < 10:
		battle.hand.append(game.data.get_card("atk_strike"))
	battle.energy = 4
	battle.enemies[0].hp = 40
	battle.enemies[0].max_hp = 40
	game.select_enemy_target(0)
	game._sync_enemy_mirror_from_current()
	scene._refresh_ui()
	scene.tutorial_overlay.hide()
	scene.backflow_alert_panel.hide()
	await _settle()

func _inspect(size: Vector2i) -> void:
	var viewport = scene.get_viewport_rect()
	var pixels = float(root.size.x) / viewport.size.x
	var battle = scene.state.battle
	var before = battle.duplicate(true)
	var rng = scene.director.rng.state
	var cards = scene.mobile_battle_card_buttons
	var controls = [scene.mobile_battle_end_turn_button, scene.mobile_battle_draw_pile_button, scene.mobile_battle_discard_pile_button, scene.mobile_battle_exhaust_pile_button]
	var areas = []
	for control in controls:
		var rect = control.get_global_rect()
		_expect(minf(rect.size.x, rect.size.y) * pixels >= 43.9, "Small battle button %s at %s" % [rect, size])
		_expect(scene.mobile_battle_player_drop_zone.get_global_rect().encloses(rect), "Button outside player area")
	for header in [scene.title_button, scene.header_config_button]:
		var rect = header.get_global_rect()
		_expect(viewport.encloses(rect) and rect.size.y * pixels >= 43.9, "Small or offscreen header button at %s" % size)
	for slot in range(scene.mobile_battle_enemy_visuals.size()):
		var enemy = scene.mobile_battle_enemy_visuals[slot]
		var frame = scene.mobile_battle_enemy_buttons[slot].get_global_rect().grow(1)
		for node in [enemy.name, enemy.hp, enemy.intent]:
			_expect(node.is_visible_in_tree() and frame.encloses(node.get_global_rect()), "Clipped enemy %d label %s at %s" % [slot, node.text, size])
		_expect(not enemy.name.get_global_rect().intersects(enemy.hp.get_global_rect()), "HP and name overlap at %s" % size)
	for button in cards + controls + scene.mobile_battle_enemy_buttons:
		var rect = button.get_global_rect()
		_expect(button.is_visible_in_tree() and viewport.encloses(rect), "Offscreen control at %s in %s" % [rect, size])
		for previous in areas:
			if rect.intersects(previous):
				_expect(false, "Overlapping controls at %s" % size)
				break
		areas.append(rect)
	_capture("hand")
	await _tap(cards[2].get_global_rect().get_center())
	var enlarged = cards[2].get_global_rect()
	print("HAND_SIZE ", size, " width_px=", roundi(enlarged.size.x * pixels), " bottom=", scene.mobile_battle_player_drop_zone.get_global_rect().end.y, " height=", viewport.size.y)
	_expect(scene.mobile_battle_selected_card_index == 2, "Could not inspect card by tapping")
	_expect(viewport.encloses(enlarged) and enlarged.size.x * pixels >= 180, "Small or clipped expanded card at %s" % size)
	_expect(not enlarged.intersects(scene.mobile_battle_player_drop_zone.get_global_rect()), "Expanded card covers player area")
	_expect(not enlarged.intersects(scene.mobile_battle_drag_hint.get_global_rect()), "Instructions behind enlarged card")
	var face = scene.mobile_battle_renderer.expanded
	if not face.is_empty():
		for label in [face.name, face.effect, face.type, face.preview_cost]:
			_expect(label.is_visible_in_tree() and enlarged.encloses(label.get_global_rect()), "Clipped expanded text at %s" % size)
		_expect(face.effect.get_content_height() <= face.effect.size.y + 1 and face.preview_cost.text.contains("逆流値+20"), "Missing effect or cost at %s" % size)
	else:
		_expect(false, "Missing full card face")
	_capture("inspect")
	await _tap(Vector2(28, enlarged.get_center().y))
	_expect(scene.mobile_battle_selected_card_index == -1 and battle == before and scene.director.rng.state == rng, "Outside tap changed battle")
	battle.energy = 0
	scene._refresh_ui()
	await _settle()
	await _tap(cards[0].get_global_rect().get_center())
	_expect(scene.mobile_battle_selected_card_index == 0 and scene.turn_forecast_bar.card_row.reason.is_visible_in_tree(), "Disabled card missing explanation")
	_expect(not scene.mobile_battle_drag_hint.text.contains("ドラッグ"), "Disabled cards should not prompt a drag")
	await _tap(Vector2(28, cards[0].get_global_rect().get_center().y))
	_expect(battle.energy == 0 and battle.hand.size() == 10, "Played disabled card")

func _outside_and_pad() -> void:
	await _battle()
	var cards = scene.mobile_battle_card_buttons
	var before = scene.state.battle.duplicate(true)
	await _tap(cards[0].get_global_rect().get_center())
	await _tap(scene.mobile_battle_end_turn_button.get_global_rect().get_center())
	_expect(scene.mobile_battle_selected_card_index < 0 and scene.state.battle == before, "Tapping outside inspection ended the turn")
	await _battle()
	await _tap(cards[0].get_global_rect().get_center())
	cards[0].grab_focus()
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_expect(scene.mobile_battle_selected_card_index < 0 and cards[1].has_focus(), "D-pad did not move from the inspected card to Guard")
	_expect(scene.turn_forecast_bar.card_row.block.text == "+5", "Gamepad forecast did not follow focus")
	var block = scene.state.battle.player_block
	await _pad(JOY_BUTTON_A)
	_expect(scene.state.battle.player_block == block + 5 and scene.state.battle.hand.size() == 9, "Gamepad did not play the highlighted Guard")

func _pad(code: JoyButton) -> void:
	var event = InputEventJoypadButton.new()
	event.button_index = code
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event.pressed = false
	root.push_input(event, true)
	await _settle()

func _hand_fonts() -> Array:
	var face = scene.mobile_battle_card_visuals[0]
	return [face.cost.get_theme_font_size("font_size"), face.name.get_theme_font_size("font_size"), face.type.get_theme_font_size("font_size"), face.effect.get_theme_font_size("normal_font_size"), scene.mobile_battle_drag_hint.get_theme_font_size("font_size")]

func _key(code: Key) -> void:
	var event = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	for down in [true, false]:
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	await _settle()

func _mixed_input() -> void:
	await _battle()
	var first = scene.mobile_battle_card_buttons[0]
	var start = first.get_global_rect().get_center()
	var before = scene.state.battle.duplicate(true)
	var enemy_pos = scene.mobile_battle_enemy_buttons[before.enemies[0].slot_index].get_global_rect().get_center()
	_press(start, true)
	_drag(start, enemy_pos)
	await _pad(JOY_BUTTON_Y)
	await _pad(JOY_BUTTON_B)
	_press(enemy_pos, false)
	await _settle()
	_expect(scene.state.battle == before and scene.mobile_battle_drag_button_index < 0, "Controller could not cancel the held card safely")
	_press(start, true)
	_drag(start, start - Vector2(0, 140))
	await _key(KEY_D)
	_expect(scene.deck_overlay.is_visible_in_tree(), "Deck shortcut did not open the deck")
	_expect(scene.mobile_battle_drag_button_index < 0, "Deck received a stale drag")
	_press(start, false)
	await _key(KEY_ESCAPE)
	_expect(not scene.deck_overlay.visible and scene.mobile_battle_drag_button_index < 0, "Deck overlay left the card pressed")
	await _tap(enemy_pos)
	_expect(scene.state.battle.energy == before.energy and scene.state.battle.hand == before.hand, "Deck overlay left a playable drag")
	await _battle()
	first.grab_focus()
	await _key(KEY_KP_ENTER)
	_expect(scene.mobile_battle_drag_button_index < 0 and scene.state.battle.hand.size() == 9, "Keypad Enter did not play exactly one card")
	first.grab_focus()
	await _pad(JOY_BUTTON_A)
	_expect(scene.state.battle.hand.size() == 8 and scene.state.battle.player_block >= 5, "Gamepad blocked after keypad Enter")

func _touch(point: Vector2, index: int, down: bool, canceled: bool = false) -> void:
	var event = InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	event.canceled = canceled
	root.push_input(event, true)

func _touch_move(point: Vector2, index: int) -> void:
	var event = InputEventScreenDrag.new()
	event.position = point
	event.index = index
	root.push_input(event, true)

func _touch_ownership() -> void:
	await _battle()
	var start = scene.mobile_battle_card_buttons[0].get_global_rect().get_center()
	var before = scene.state.battle.duplicate(true)
	var target = scene.mobile_battle_enemy_buttons[before.enemies[0].slot_index].get_global_rect().get_center()
	_press(start, true)
	_drag(start, target)
	_touch(target, 2, false)
	await _settle()
	_expect(scene.mobile_battle_drag_active and scene.state.battle == before, "Second touch released a mouse drag")
	_press(start, false)
	await _battle()
	for cancel in [true, false]:
		_touch(start, 3, true)
		_touch_move(target, 3)
		await _settle()
		_expect(scene.mobile_battle_drag_active, "Touch did not start a drag")
		_touch(start, 5, true)
		_touch_move(start, 5)
		_touch(target, 5, false)
		_expect(scene.mobile_battle_drag_active and scene.state.battle.energy == 4, "Second finger interrupted a drag")
		_touch(target, 3, false, cancel)
		await _settle()
		_expect(scene.mobile_battle_drag_button_index < 0 and scene.state.battle.energy == (4 if cancel else 2) and scene.state.battle.hand.size() == (10 if cancel else 9), "Incorrect touch release, canceled=%s" % cancel)

func _play() -> void:
	var cards = scene.mobile_battle_card_buttons
	var battle = scene.state.battle
	var enemy = scene.mobile_battle_enemy_buttons[battle.enemies[0].slot_index]
	for attack in [true, false]:
		var count = battle.hand.size()
		var energy = battle.energy
		var block = battle.player_block
		await _tap(cards[0].get_global_rect().get_center())
		var area = cards[0].get_global_rect()
		var start = area.position + area.size * Vector2(0.5, 0.81)
		_press(start, true)
		await process_frame
		var target = enemy.get_global_rect() if attack else scene.mobile_battle_player_drop_zone.get_global_rect()
		_drag(start, target.get_center())
		await _settle()
		_expect(scene.mobile_battle_drag_active and scene.mobile_battle_drag_button_index == 0, "Wrong card dragged from description")
		_expect(cards[0].get_global_rect().get_center().distance_to(target.get_center()) < 3.0, "Dragged card %s left pointer %s" % [cards[0].get_global_rect(), target.get_center()])
		_expect(cards[0].get_global_rect().size.x < area.size.x, "Expanded card still obscures target")
		_capture("attack" if attack else "guard")
		_press(target.get_center(), false)
		await _settle()
		_expect(battle.hand.size() == count - 1 and battle.energy == energy - (2 if attack else 1), "Card did not play exactly once")
		if attack:
			_expect(battle.enemies[0].statuses.get("vulnerable") == 1, "Wrong enemy received the attack")
		else:
			_expect(battle.player_block > block, "Player area failed to receive guard")

func _rotate() -> void:
	await _battle()
	var first = scene.mobile_battle_card_buttons[0]
	await _tap(first.get_global_rect().get_center())
	var origin = first.get_global_rect().get_center()
	_press(origin, true)
	_drag(origin, origin - Vector2(0, 160))
	await process_frame
	_expect(scene.mobile_battle_drag_active, "Drag did not begin before rotation")
	var before = scene.state.battle.duplicate(true)
	await _resize(Vector2i(1280, 720))
	_expect(not scene.mobile_battle_drag_active and scene.mobile_battle_drag_button_index == -1, "Rotation kept a stale drag")
	await _resize(Vector2i(390, 844))
	_press(scene.mobile_battle_enemy_buttons[0].get_global_rect().get_center(), false)
	await _settle()
	_expect(scene.state.battle == before and first.scale == Vector2.ONE and scene.mobile_battle_selected_card_index == -1, "Rotation committed a stale drag")
	await _tap(first.get_global_rect().get_center())
	_expect(scene.mobile_battle_selected_card_index == 0, "Could not reopen a card after rotation")

func _tap(point: Vector2) -> void:
	_press(point, true)
	await process_frame
	_press(point, false)
	await _settle()

func _press(point: Vector2, down: bool) -> void:
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = point
	root.push_input(event, true)

func _drag(start: Vector2, end: Vector2) -> void:
	var event = InputEventMouseMotion.new()
	event.position = end
	event.relative = end - start
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)

func _capture(label: String) -> void:
	var folder = OS.get_environment("COGAME_ENEMY_QA_DIR")
	if folder.is_empty():
		return
	var filename = "portrait-hand-%d-%d-%s.png" % [int(pixel), root.size.x, label]
	_expect(root.get_texture().get_image().save_png(folder.path_join(filename)) == OK, "Could not save " + filename)

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
