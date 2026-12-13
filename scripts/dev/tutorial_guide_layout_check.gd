extends SceneTree

const State = preload("res://scripts/core/run_state.gd")

# Exercise the real acknowledgement callback without saving a fixture over a run.
class GuideDirector extends "res://scripts/core/run_director.gd":
	func save_run() -> bool:
		return true

var scene
var failures := []

func _init() -> void:
	OS.unset_environment("COGAME_AUTO_LOAD_SLOT")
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
	scene.director = GuideDirector.new()
	scene.director.setup(scene.state, 99, false)
	scene.settings.reduced_motion = true
	for bounds in [Vector2i(1280, 720), Vector2i(844, 390), Vector2i(568, 270), Vector2i(540, 960), Vector2i(796, 900), Vector2i(390, 844), Vector2i(390, 658), Vector2i(320, 568)]:
		root.size = bounds
		DisplayServer.window_set_size(bounds)
		await process_frame
		await process_frame
		if scene._is_portrait_mock_view() != (bounds.x < bounds.y):
			failures.append("Guide layout QA requires a resizable window")
			break
		for scale in [1.0, 1.15, 1.3]:
			scene.settings.text_scale = scale
			scene._apply_accessibility_settings()
			await _day_one()
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.3).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("TUTORIAL_GUIDE_LAYOUT_OK")
	quit(0 if failures.is_empty() else 1)

func _day_one() -> void:
	var game = scene.director
	var state = scene.state
	state.reset(game.data.run_config, game.data.starting_deck(), 1, {}, true)
	await _guide("day_intro")
	game._open_night_map()
	await _guide("night_map")
	game.enter_night_node(state.night_frontier.front())
	await _guide("battle_basic")
	game.debug_win_battle()
	game.skip_card_reward()
	game.enter_night_node(state.night_frontier.front())
	await _guide("battle_formation")

func _guide(id: String) -> void:
	scene._refresh_ui()
	for i in range(4):
		await process_frame
	var context = "%s at %s %.2fx" % [id, root.size, scene.settings.text_scale]
	var screen = scene.get_viewport_rect()
	var panel = scene.tutorial_guide_panel.get_global_rect()
	var body = scene.tutorial_guide_label
	var button = scene.tutorial_guide_button
	if scene.tutorial_active_hint_id != id or not button.is_visible_in_tree():
		failures.append(context + " missing guide")
		return
	if not screen.encloses(panel) or not panel.encloses(button.get_global_rect()):
		failures.append(context + " panel or OK outside viewport")
	if button.get_global_rect().size.y * root.size.y / screen.size.y < 44.0:
		failures.append(context + " small OK touch target")
	if not panel.encloses(body.get_global_rect()) or body.get_line_count() != body.get_visible_line_count():
		failures.append(context + " clipped instructions")
	if id == "battle_basic" and body.text.contains("ドラッグ") != scene.mobile_battle_panel.is_visible_in_tree():
		failures.append(context + " instructions do not match card controls")
	if id == "battle_formation" and body.text.contains("重ね") != scene.mobile_battle_panel.is_visible_in_tree():
		failures.append(context + " instructions do not match targeting")
	if scene._is_portrait_mock_view() or root.size.x < 1100:
		var pixels = root.size.x / screen.size.x
		if body.get_global_transform().get_scale() != Vector2.ONE:
			failures.append(context + " magnified low-resolution guide")
		if body.get_theme_font_size("font_size") * pixels < 12.5 * scene.settings.text_scale:
			failures.append(context + " too small for a phone")
	elif body.get_theme_font_size("font_size") != roundi(19 * scene.settings.text_scale):
		failures.append(context + " lost text scaling")
	var ring = scene.tutorial_focus_ring
	if id == "battle_basic" and root.size == Vector2i(844, 390) and scene.settings.text_scale == 1.3:
		for size in [Vector2i(390, 844), Vector2i(844, 390)]:
			root.size = size
			DisplayServer.window_set_size(size)
			for _frame in range(6):
				await process_frame
			if body.text.contains("ドラッグ") != scene.mobile_battle_panel.is_visible_in_tree():
				failures.append("Rotation lost the card instructions at %s" % size)
		panel = scene.tutorial_guide_panel.get_global_rect()
	if id == "night_map" and root.size == Vector2i(1280, 720) and scene.settings.text_scale == 1.3:
		await _rotate_map(Vector2i(796, 900))
		await _rotate_map(Vector2i(1280, 720))
		panel = scene.tutorial_guide_panel.get_global_rect()
	if not ring.is_visible_in_tree() or not screen.encloses(ring.get_global_rect()):
		failures.append(context + " highlight missing or outside screen")
	if id == "night_map":
		var buttons = scene.mobile_night_buttons if scene.mobile_night_panel.is_visible_in_tree() else scene.action_buttons
		var first = buttons[0].get_global_rect()
		if not ring.get_global_rect().encloses(first) or not scene.game_scroll.get_global_rect().encloses(first):
			failures.append(context + " first available node outside highlight or scroll area")
	if ring.is_visible_in_tree() and panel.intersects(ring.get_global_rect()):
		failures.append(context + " covered the highlighted area")
	var output = OS.get_environment("COGAME_GUIDE_DIR")
	if output != "" and scene.settings.text_scale == 1.3 and (root.size.x in [1280, 844, 568, 540, 320] or root.size == Vector2i(390, 844)):
		var path = output.path_join("guide-%s-%d-%s.png" % [OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), root.size.x, id])
		if root.get_texture().get_image().save_png(path) != OK:
			failures.append(context + " capture failed")
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = button.get_global_rect().get_center()
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event.pressed = false
	root.push_input(event, true)
	await process_frame
	if scene.tutorial_overlay.visible or not scene.state.tutorial_hints_seen.get(id, false):
		failures.append(context + " pointer did not acknowledge OK")

func _rotate_map(bounds: Vector2i) -> void:
	root.size = bounds
	DisplayServer.window_set_size(bounds)
	for i in range(6):
		await process_frame
	var ring = scene.tutorial_focus_ring
	var buttons = scene.mobile_night_buttons if scene.mobile_night_panel.is_visible_in_tree() else scene.action_buttons
	var button = buttons[0]
	if not button.is_visible_in_tree() or not ring.is_visible_in_tree() or not ring.get_global_rect().encloses(button.get_global_rect()) or not scene.get_viewport_rect().encloses(ring.get_global_rect()):
		failures.append("Lost the first route node after rotating to %s" % bounds)
