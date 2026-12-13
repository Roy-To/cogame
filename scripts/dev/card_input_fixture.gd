extends "res://scripts/dev/scripted_input_fixture.gd"

var failures = []

# Web sends the finger event and emulates a click on the same button.
func _gesture(button: Button, kind: String) -> void:
	var point = button.get_global_rect().get_center()
	await _touch(point, 0, true)
	await _pointer(point, true, InputEvent.DEVICE_ID_EMULATION)
	if kind == "rotate":
		await _resize(Vector2i(1280, 720))
		await _resize(Vector2i(390, 844))
	elif kind in ["swipe", "scroll", "vertical"]:
		var drag = InputEventScreenDrag.new()
		drag.index = 0
		match kind:
			"swipe": drag.position = point + Vector2(50, 10)
			"scroll": drag.position = point + Vector2(0, -24)
			"vertical": drag.position = point + Vector2(0, -60)
		root.push_input(drag, true)
		await process_frame
	await _touch(point, 0, false, kind == "cancel")
	await _pointer(point, false, InputEvent.DEVICE_ID_EMULATION)
	await _settle()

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

func _check_portrait_header(host) -> void:
	var pixels = float(root.size.x) / host.get_viewport_rect().size.x
	var left = 0.0
	var row = host.deck_button.global_position.y
	for button in [host.deck_button, host.title_button, host.header_config_button]:
		var rect = button.get_global_rect()
		var context = "%s at %s x%s" % [button.text, root.size, host.settings.text_scale]
		_expect(button.is_visible_in_tree() and host.get_viewport_rect().encloses(rect), "Missing header action: " + context)
		_expect(rect.position.x >= left and is_equal_approx(row, rect.position.y), "Wrapped or overlapping header: " + context)
		_expect(minf(rect.size.x, rect.size.y) * pixels >= 43.9, "Small header action: " + context)
		_expect(button.get_theme_font_size("font_size") * pixels >= 12.0 * host.settings.text_scale, "Tiny header text: " + context)
		left = rect.end.x
