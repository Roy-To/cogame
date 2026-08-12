extends SceneTree

const MainSceneClass = preload("res://scripts/main.gd")

class NightMapInputSpy extends MainSceneClass:
	var selected_route_indices = []

	func _on_route_node_pressed(index: int) -> void:
		selected_route_indices.append(index)

func _init() -> void:
	_run_check.call_deferred()

func _run_check() -> void:
	var scroll = ScrollContainer.new()
	scroll.size = Vector2(500, 200)
	var content = Control.new()
	content.custom_minimum_size = Vector2(2000, 200)
	scroll.add_child(content)
	root.add_child(scroll)
	await process_frame
	var scene = NightMapInputSpy.new()
	scene.mobile_night_scroll = scroll
	var button = Button.new()
	button.set_meta("route_index", 7)
	scene.mobile_night_buttons = [button]

	scroll.scroll_horizontal = 300
	_send_touch(scene, true, 3, Vector2(200, 80))
	_send_touch_drag(scene, 3, Vector2(100, 80), Vector2(-100, 0))
	_send_touch(scene, false, 3, Vector2(100, 80))
	if scroll.scroll_horizontal != 400:
		_fail("Touch drag did not scroll from its press position")
		return
	if not scene.mobile_night_scroll_drag_moved or scene.mobile_night_scroll_touch_index != -1:
		_fail("Touch drag suppression state was not retained through release")
		return
	scene._on_mobile_night_node_pressed(0)
	if not scene.selected_route_indices.is_empty():
		_fail("A synthesized button press selected a night node after touch drag")
		return
	if scene.mobile_night_scroll_drag_moved:
		_fail("Touch drag suppression was not consumed by the synthesized press")
		return

	_send_touch(scene, true, 4, Vector2(160, 80))
	_send_touch_drag(scene, 4, Vector2(156, 80), Vector2(-4, 0))
	_send_touch(scene, false, 4, Vector2(156, 80))
	if scene.mobile_night_scroll_drag_moved or scroll.scroll_horizontal != 400:
		_fail("Sub-threshold touch movement was treated as a drag")
		return
	scene._on_mobile_night_node_pressed(0)
	if scene.selected_route_indices != [7]:
		_fail("A touch tap did not reach night-node selection")
		return

	scroll.scroll_horizontal = 300
	var mouse_press = InputEventMouseButton.new()
	mouse_press.button_index = MOUSE_BUTTON_LEFT
	mouse_press.pressed = true
	mouse_press.position = Vector2(200, 80)
	scene._on_mobile_night_scroll_gui_input(mouse_press)
	var mouse_drag = InputEventMouseMotion.new()
	mouse_drag.position = Vector2(100, 80)
	scene._on_mobile_night_scroll_gui_input(mouse_drag)
	var mouse_release = InputEventMouseButton.new()
	mouse_release.button_index = MOUSE_BUTTON_LEFT
	mouse_release.pressed = false
	mouse_release.position = Vector2(100, 80)
	scene._on_mobile_night_scroll_gui_input(mouse_release)
	scene._on_mobile_night_node_pressed(0)
	if scene.selected_route_indices != [7] or scroll.scroll_horizontal != 400:
		_fail("Existing mouse drag suppression changed")
		return

	print("MOBILE_NIGHT_TOUCH_DRAG_OK")
	button.free()
	scene.free()
	scroll.queue_free()
	await process_frame
	quit()

func _send_touch(scene, pressed: bool, index: int, position: Vector2) -> void:
	var event = InputEventScreenTouch.new()
	event.pressed = pressed
	event.index = index
	event.position = position
	scene._on_mobile_night_scroll_gui_input(event)

func _send_touch_drag(scene, index: int, position: Vector2, relative: Vector2) -> void:
	var event = InputEventScreenDrag.new()
	event.index = index
	event.position = position
	event.relative = relative
	scene._on_mobile_night_scroll_gui_input(event)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
