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
var slider: HSlider
var previous_volume: float

func bind(game) -> void:
	host = game
	for control in [host.config_master_slider, host.config_bgm_slider, host.config_se_slider]:
		control.gui_input.connect(_begin_volume.bind(control))
	for button in host.action_buttons:
		watch(button, true)
	for button in host.mobile_adv_choice_buttons:
		watch(button)
	for button in host.mobile_day_buttons:
		watch(button)
	for button in host.mobile_night_buttons:
		watch(button)
	for button in [host.tutorial_guide_button, host.mobile_battle_end_turn_button]:
		watch(button)
	for button in [host.deck_button, host.title_button, host.header_config_button]:
		watch(button)
	for button in [host.mobile_event_choice_preview.back_button, host.mobile_event_choice_preview.execute_button]:
		watch(button)
	for button in [host.deck_close_button, host.deck_preview_close_button, host.deck_preview_reward_button, host.deck_preview_delete_button]:
		watch(button)
	for button in [host.relic_reward_button, host.relic_purchase_button, host.relic_detail_close_button]:
		watch(button)

func watch(button: Button, shared_action: bool = false) -> void:
	button.gui_input.connect(_begin.bind(button, shared_action))

func _begin_volume(event: InputEvent, control: HSlider) -> void:
	# On Web the emulated mouse press can reach the native slider before
	# the touch. Remember the value on the first of the two input events.
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION and event.pressed and finger < 0:
		slider = control
		previous_volume = control.value
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		if slider != control:
			slider = control
			previous_volume = control.value
		_start(event.index, control.get_global_transform() * event.position)
		_track_scroll(host.menu_navigation.config_scroll)

func _track_scroll(scroll: ScrollContainer) -> void:
	list = scroll
	offset = Vector2(scroll.scroll_horizontal, scroll.scroll_vertical)

func _begin(event: InputEvent, button: Button, shared_action: bool) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION or button.disabled:
		return
	if shared_action and (host.state == null or (host.state.phase != "card_reward" and not host._uses_option_list() and not host._story_phase_supported())):
		return
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		target = button
		_start(event.index, button.get_global_transform() * event.position)
		# Touches starting on an option would otherwise stop at the button
		# instead of scrolling the form. The fixed actions are outside it.
		if host.config_panel.is_visible_in_tree() and host.menu_navigation.config_scroll.is_ancestor_of(button):
			_track_scroll(host.menu_navigation.config_scroll)
	elif finger < 0 and (event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed)):
		# The button can still be down when the layout changes under it.
		target = button

func _start(index: int, point: Vector2) -> void:
	finger = index
	start = point
	threshold = host.TOUCH_SCROLL_THRESHOLD * host.get_viewport_rect().size.x / maxf(1, host.get_window().size.x)

func handle(event: InputEvent, deck_open: bool) -> bool:
	if dragging and event is InputEventMouseMotion:
		return true
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		if finger < 0 and event is InputEventMouseButton and not event.pressed:
			slider = null
		return false
	if deck_open and finger < 0 and event is InputEventScreenTouch and event.pressed and not event.canceled:
		var scroll = host.deck_canvas.get_parent()
		for bar in [scroll.get_v_scroll_bar(), scroll.get_h_scroll_bar()]:
			if bar.is_visible_in_tree() and bar.get_global_rect().has_point(event.position):
				return false
		if scroll.get_global_rect().has_point(event.position):
			_start(event.index, event.position)
			_track_scroll(scroll)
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
			var delta = event.position - start
			if slider != null and (list == null or absf(delta.x) > absf(delta.y)):
				# Let the native slider handle a horizontal drag, even if it
				# later strays vertically. A canceled drag still restores it.
				list = null
			else:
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
	if slider != null:
		slider.value = previous_volume
		slider = null
	# Clearing button_pressed only changes toggle buttons. Disabling a
	# button cancels its pending press without emitting the pressed signal.
	if is_instance_valid(target) and not target.disabled:
		target.disabled = true
		target.disabled = false
		if target == host.night_preview.source:
			host.night_preview.clear()
	target = null

func _clear() -> void:
	target = null
	slider = null
	finger = -1
	list = null
	dragging = false
