extends RefCounted

# Keep native Button feedback and keyboard activation. A touch also sends
# a mouse click, even when the original finger was canceled on the Web.
var target: Button
var finger = -1
var start: Vector2
var threshold: float

func bind(host) -> void:
	for button in host.action_buttons + [host.deck_preview_close_button, host.deck_preview_reward_button]:
		button.gui_input.connect(_begin.bind(host, button))

func _begin(event: InputEvent, host, button: Button) -> void:
	if not event is InputEventScreenTouch or not event.pressed or event.canceled or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if target != null or button.disabled or host.state == null or host.state.phase != "card_reward":
		return
	target = button
	finger = event.index
	start = button.get_global_transform() * event.position
	threshold = host.TOUCH_SCROLL_THRESHOLD * host.get_viewport_rect().size.x / maxf(1, host.get_window().size.x)

func handle(event: InputEvent) -> bool:
	if target == null or event.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if event.index != finger:
			return true
		if start.distance_to(event.position) > threshold or (event is InputEventScreenTouch and event.canceled):
			cancel()
		elif event is InputEventScreenTouch and not event.pressed:
			target = null
			finger = -1
	elif event.is_action_pressed("game_confirm") or event.is_action_pressed("ui_accept"):
		return true
	elif event.is_action_pressed("game_cancel") or event.is_action_pressed("game_deck"):
		cancel()
	return false

func cancel() -> void:
	# Clearing button_pressed only changes toggle buttons. Disabling a
	# button cancels its pending press without emitting the pressed signal.
	if is_instance_valid(target) and not target.disabled:
		target.disabled = true
		target.disabled = false
	target = null
	finger = -1
