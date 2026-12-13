extends SceneTree

const RunDirectorClass = preload("res://scripts/core/run_director.gd")

func _init() -> void:
	root.size = Vector2i(1240, 720)
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	_run_check.call_deferred(scene)

func _run_check(scene) -> void:
	for _frame in range(3):
		await process_frame
	if scene.distortion_badge.is_empty():
		_fail("Header distortion icon was not created")
		return
	var panel = scene.distortion_badge.get("panel")
	var icon = scene.distortion_badge.get("icon")
	if panel == null or icon == null:
		_fail("Header distortion badge is incomplete")
		return
	if panel.get_child_count() != 1 or panel.get_child(0) != icon:
		_fail("Distortion is rendered as multiple indicators instead of one changing icon")
		return
	if not icon is TextureRect:
		_fail("Header distortion indicator is not a texture icon")
		return
	if scene.landscape_battle_distortion_icon == null:
		_fail("Landscape battle header distortion icon was not created")
		return
	var night_distortion_icon = scene.landscape_night_hud.get("distortion_icon")
	if night_distortion_icon == null:
		_fail("Landscape non-battle header distortion icon was not created")
		return

	for hud in [scene.landscape_day_hud, scene.landscape_adv_hud, scene.landscape_action_hud]:
		if hud["route_guide"].visible:
			_fail("Night route legend leaked into another landscape screen")
			return
	if not scene.landscape_night_hud["route_guide"].visible:
		_fail("Night route legend is missing")
		return

	scene.state = RunState.new()
	var texture_paths = {}
	for level in range(scene.DISTORTION_ICON_MAX_LEVEL + 1):
		scene.state.distortion = level
		var texture = scene._distortion_icon_texture()
		if texture == null:
			_fail("Distortion icon is missing for level %d" % level)
			return
		texture_paths[texture.resource_path] = true
	if texture_paths.size() != scene.DISTORTION_ICON_MAX_LEVEL + 1:
		_fail("Distortion levels do not resolve to distinct progressive icon assets")
		return
	for landscape_icon in [scene.landscape_battle_distortion_icon, night_distortion_icon]:
		landscape_icon.texture = scene._distortion_icon_texture()
		landscape_icon.tooltip_text = scene._distortion_icon_tooltip()
		if landscape_icon.texture == null or landscape_icon.tooltip_text == "":
			_fail("Landscape distortion icon has no progressive texture or hover explanation")
			return

	scene.director = RunDirectorClass.new()
	scene.director.setup(scene.state, 97, false)
	scene.state.relics = ["shared_worn_coin"]
	var night_relic_flow = scene.landscape_night_hud.get("relic_flow")
	for relic_flow in [scene.landscape_battle_relic_flow, night_relic_flow]:
		scene._refresh_landscape_relic_strip(relic_flow, 48)
		if relic_flow == null or relic_flow.get_child_count() != 1:
			_fail("Landscape header relic strip is missing")
			return
		var relic_button = relic_flow.get_child(0)
		if not relic_button is Button or relic_button.custom_minimum_size.x < 48:
			_fail("Landscape relic icon is not large enough")
			return
		if relic_button.tooltip_text != "":
			_fail("Landscape relic still uses a hover explanation")
			return
		relic_button.pressed.emit()
		if not scene.relic_detail_overlay.visible or scene.relic_detail_icon.texture == null or scene.relic_detail_description_label.text == "":
			_fail("Clicking a relic did not open the centered icon and description popup")
			return
		scene._hide_relic_detail_popup()

	scene.state.phase = "night_map"
	scene.mobile_night_panel.visible = true
	# Headless Godot reports a 64x64 window, so the responsive map uses
	# vertical scrolling. Isolate the real scroll control for this horizontal drag.
	await process_frame
	scene.mobile_night_scroll.reparent(root, false)
	scene.mobile_night_scroll.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	scene.mobile_night_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scene.mobile_night_scroll.size = Vector2(500, 200)
	scene.mobile_night_canvas.custom_minimum_size = Vector2(2000, 200)
	scene.mobile_night_canvas.size = Vector2(2000, 200)
	await process_frame
	scene.mobile_night_scroll.scroll_horizontal = 300
	var press = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(200, 80)
	scene._on_mobile_night_scroll_gui_input(press)
	var drag = InputEventMouseMotion.new()
	drag.position = Vector2(100, 80)
	scene._on_mobile_night_scroll_gui_input(drag)
	if scene.mobile_night_scroll.scroll_horizontal != 400:
		_fail("Night map did not scroll by the mouse drag distance")
		return
	if scene._night_scroll_drag_target(300, 200.0, 100.0) != 400 or not scene.mobile_night_scroll_drag_moved or scene.mobile_night_scroll.mouse_default_cursor_shape != Control.CURSOR_DRAG:
		_fail("Night map did not calculate horizontal mouse dragging")
		return
	var release = InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = Vector2(100, 80)
	scene._on_mobile_night_scroll_gui_input(release)
	if scene.mobile_night_scroll_dragging:
		_fail("Night map mouse drag did not finish on release")
		return

	print("HEADER_DISTORTION_ICON_OK")
	scene.mobile_night_scroll.queue_free()
	scene.queue_free()
	await process_frame
	quit()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
