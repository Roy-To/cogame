extends RefCounted

# Keep native Button feedback and keyboard activation. A touch also sends
# a mouse click, even when the original finger was canceled on the Web.
var target: Button
var finger = -1
var start: Vector2
var threshold: float
var host
var list: ScrollContainer
var offset: Vector2
var dragging = false

func bind(game) -> void:
	host = game
	for button in host.action_buttons:
		watch(button, true)
	for button in host.mobile_adv_choice_buttons:
		watch(button)
	for button in [host.deck_button, host.title_button, host.header_config_button]:
		watch(button)
	for button in [host.mobile_event_choice_preview.back_button, host.mobile_event_choice_preview.execute_button]:
		watch(button)
	for button in [host.deck_close_button, host.deck_preview_close_button, host.deck_preview_reward_button, host.deck_preview_delete_button]:
		watch(button)

func watch(button: Button, shared_action: bool = false) -> void:
	button.gui_input.connect(_begin.bind(button, shared_action))

func _begin(event: InputEvent, button: Button, shared_action: bool) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION or button.disabled:
		return
	if shared_action and (host.state == null or (host.state.phase != "card_reward" and not host._story_phase_supported())):
		return
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		target = button
		_start(event.index, button.get_global_transform() * event.position)
	elif finger < 0 and (event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed)):
		# The button can still be down when the layout changes under it.
		target = button

func _start(index: int, point: Vector2) -> void:
	finger = index
	start = point
	threshold = host.TOUCH_SCROLL_THRESHOLD * host.get_viewport_rect().size.x / maxf(1, host.get_window().size.x)

func handle(event: InputEvent, deck_open: bool) -> bool:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return dragging and event is InputEventMouseMotion
	if deck_open and finger < 0 and event is InputEventScreenTouch and event.pressed and not event.canceled:
		var scroll = host.deck_canvas.get_parent()
		for bar in [scroll.get_v_scroll_bar(), scroll.get_h_scroll_bar()]:
			if bar.is_visible_in_tree() and bar.get_global_rect().has_point(event.position):
				return false
		if scroll.get_global_rect().has_point(event.position):
			_start(event.index, event.position)
			list = scroll
			offset = Vector2(scroll.scroll_horizontal, scroll.scroll_vertical)
	if finger < 0:
		if event.is_action_released("ui_accept") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed):
			target = null
		return false
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if event.index != finger:
			return true
		if event is InputEventScreenTouch and event.canceled:
			cancel()
			return false
		if not dragging and start.distance_to(event.position) > threshold:
			_cancel_press()
			dragging = true
		if dragging and list != null and event is InputEventScreenDrag:
			var next = offset + start - event.position
			list.scroll_horizontal = roundi(next.x)
			list.scroll_vertical = roundi(next.y)
			return true
		if event is InputEventScreenTouch and not event.pressed:
			_clear()
	elif event.is_action_pressed("game_confirm") or event.is_action_pressed("ui_accept"):
		return true
	elif event.is_action_pressed("game_cancel") or event.is_action_pressed("game_deck"):
		cancel()
	return false

func cancel() -> void:
	_cancel_press()
	_clear()

func _cancel_press() -> void:
	# Clearing button_pressed only changes toggle buttons. Disabling a
	# button cancels its pending press without emitting the pressed signal.
	if is_instance_valid(target) and not target.disabled:
		target.disabled = true
		target.disabled = false
	target = null

func _clear() -> void:
	target = null
	finger = -1
	list = null
	dragging = false
