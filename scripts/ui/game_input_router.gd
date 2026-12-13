extends RefCounted

const DIRECTIONS = {"ui_left": SIDE_LEFT, "ui_up": SIDE_TOP, "ui_right": SIDE_RIGHT, "ui_down": SIDE_BOTTOM}

# Only the foremost dialog may receive shortcuts. Leave its own GUI events
# to Godot, including scrolling and activation of focused controls.
static func _active_overlay(host) -> Control:
	for panel in [host.relic_detail_overlay, host.deck_preview_overlay, host.deck_overlay]:
		if panel != null and panel.is_visible_in_tree():
			return panel
	return host.menu_navigation.active_panel()

static func route(host, event: InputEvent) -> void:
	if host.mobile_battle_drag_button_index >= 0:
		if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse:
			var finger = event.index if event is InputEventScreenTouch or event is InputEventScreenDrag else -1
			if finger != host.mobile_battle_drag_touch_index:
				host.get_viewport().set_input_as_handled()
				return
			if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.canceled:
				host._cancel_mobile_battle_drag()
				host.get_viewport().set_input_as_handled()
				return
	var changed = host.input_mode_manager.observe(event)
	# Hiding a two-line keyboard hint on touch-down can slide a different
	# option under the emulated mouse press. Reflow after the click instead.
	var options = host._uses_option_list()
	if options and event is InputEventMouseButton and not event.pressed:
		host.call_deferred("_refresh_input_prompt")
	if changed:
		host.call_deferred("_ensure_phase_focus")
		if not options or host.input_mode_manager.uses_focus_navigation() or (event is InputEventMouseMotion and host.card_touch.finger < 0):
			host._refresh_input_prompt()
		host.card_forecast.input_changed()
		if host.deck_overlay.visible:
			host.deck_controller.update_card_focus()
	var overlay = _active_overlay(host)
	if host.card_touch.handle(event, overlay == host.deck_overlay):
		host.get_viewport().set_input_as_handled()
		return
	if overlay != null:
		_reset_main_touch_scroll(host)
		_route_overlay(host, overlay, event)
		return
	if changed:
		host.story_preview.input_changed(event)
	if _dismiss_card_inspection(host, event):
		return
	if _handle_semantic_input(host, event) or _handle_main_touch_scroll(host, event):
		return
	if host.event_preview_text_scroll_active:
		if _is_motion(event):
			host._update_event_preview_text_scroll(event.position)
		elif _is_release(event):
			host.event_preview_text_scroll_active = false
		return
	if host.mobile_battle_drag_button_index < 0:
		return
	if _is_motion(event):
		if host.mobile_battle_text_scroll_active:
			host._update_mobile_battle_card_text_scroll(event.position)
		else:
			host._update_mobile_battle_card_drag(event.position)
	elif _is_release(event):
		host._finish_mobile_battle_card_drag(event.position)

static func _dismiss_card_inspection(host, event: InputEvent) -> bool:
	var index = host.mobile_battle_selected_card_index
	if index < 0 or host.mobile_battle_drag_button_index >= 0 or not host.mobile_battle_card_focus_scrim.is_visible_in_tree():
		return false
	var touch = event is InputEventScreenTouch and event.pressed
	var click = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if not touch and not click:
		return false
	if not host.mobile_battle_panel.get_global_rect().has_point(event.position) or host.mobile_battle_card_buttons[index].get_global_rect().has_point(event.position):
		return false
	# The turn and pile buttons are above the scrim. Consume the outside press
	# before Godot can give them focus. A synthesized click closes it once.
	if not touch or not Input.is_emulating_mouse_from_touch():
		host._on_mobile_battle_card_focus_scrim_gui_input(event)
	host.get_viewport().set_input_as_handled()
	return true

static func _is_motion(event: InputEvent) -> bool:
	return event is InputEventMouseMotion or event is InputEventScreenDrag

static func _is_release(event: InputEvent) -> bool:
	return (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed) or (event is InputEventScreenTouch and not event.pressed)

static func _route_overlay(host, overlay: Control, event: InputEvent) -> void:
	if overlay not in [host.relic_detail_overlay, host.deck_preview_overlay, host.deck_overlay]:
		if host.menu_navigation.route(overlay, event, _pressed_side(event)):
			host.get_viewport().set_input_as_handled()
		return
	var cancel = event.is_action_pressed("ui_cancel") or event.is_action_pressed("game_cancel")
	var reading = overlay == host.deck_preview_overlay and host.deck_preview_text_scroll_active
	if reading and (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse):
		var finger = event.index if event is InputEventScreenTouch or event is InputEventScreenDrag else -1
		if finger != host.deck_controller.preview_scroll_finger:
			host.get_viewport().set_input_as_handled()
			return
	if overlay == host.relic_detail_overlay and cancel:
		host._hide_relic_detail_popup()
	elif overlay == host.deck_preview_overlay and cancel:
		host._hide_deck_card_preview()
	elif overlay == host.deck_overlay and (cancel or (event.is_action_pressed("game_deck") and host.deck_overlay_source == "deck")):
		host._on_deck_overlay_close_pressed()
	elif reading and (_is_motion(event) or _is_release(event)):
		if _is_motion(event):
			host._update_deck_preview_text_scroll(event.position)
		else:
			host.deck_preview_text_scroll_active = false
		return
	elif _navigate_dialog(host, overlay, event):
		host.get_viewport().set_input_as_handled()
		return
	elif event.is_action_pressed("game_confirm") or event.is_action_pressed("ui_accept"):
		var focused = host.get_viewport().gui_get_focus_owner()
		# Keep navigation inside the dialog while the text is held, but
		# require release before a second device can confirm a choice.
		if not reading and focused != null and overlay.is_ancestor_of(focused) and focused.is_visible_in_tree():
			return
	else:
		return
	host.get_viewport().set_input_as_handled()

static func _pressed_side(event: InputEvent) -> int:
	for direction in DIRECTIONS:
		if event.is_action_pressed(direction, true):
			return DIRECTIONS[direction]
	return -1

# Focus can otherwise escape to cards or phase buttons behind the dialog.
static func _navigate_dialog(host, overlay: Control, event: InputEvent) -> bool:
	var side = _pressed_side(event)
	var forward = event.is_action_pressed("ui_focus_next", true, true)
	var back = event.is_action_pressed("ui_focus_prev", true)
	if side < 0 and not forward and not back:
		return false
	var focused = host.get_viewport().gui_get_focus_owner()
	if focused == null or not overlay.is_ancestor_of(focused):
		_focus_dialog(host, overlay)
		return true
	if overlay == host.deck_overlay:
		var next: Control
		if side >= 0:
			next = focused.find_valid_focus_neighbor(side)
		else:
			next = focused.find_next_valid_focus() if forward else focused.find_prev_valid_focus()
		if next != null and overlay.is_ancestor_of(next):
			next.grab_focus()
		elif side == SIDE_BOTTOM and host.deck_controller.filters.is_ancestor_of(focused) and not host.deck_card_buttons.is_empty():
			# A control behind the deck can be geometrically closer to the
			# filter than the only remaining card. Stay in the filtered list.
			host.deck_card_buttons.front().grab_focus()
		elif forward or back:
			if back and not host.deck_card_buttons.is_empty():
				host.deck_card_buttons.back().grab_focus()
			else:
				host.deck_close_button.grab_focus()
		return true
	var buttons = [host.deck_preview_close_button, host.deck_preview_delete_button, host.deck_preview_reward_button]
	if overlay == host.relic_detail_overlay:
		buttons = [host.relic_purchase_button, host.relic_reward_button, host.relic_detail_close_button]
	for button in buttons:
		if button != focused and button.is_visible_in_tree() and not button.disabled:
			button.grab_focus()
			break
	return true

static func _focus_dialog(host, overlay: Control) -> void:
	if overlay == host.relic_detail_overlay:
		host.relic_detail_close_button.grab_focus()
	elif overlay in [host.deck_overlay, host.deck_preview_overlay]:
		host.deck_controller.focus_default()
	else:
		host.menu_navigation.ensure_focus(overlay)

# Godot's geometric focus search can pick labels inside a card or ignore
# the second row while it is scrolled out of the hand. Use the hand order.
static func _navigate_hand(host, side: int) -> bool:
	if side < 0:
		return false
	var focused = host.get_viewport().gui_get_focus_owner()
	if focused == null:
		ensure_phase_focus(host)
		return true
	var count = mini(host.action_buttons.size(), host.state.battle.get("hand", []).size())
	var index = host.action_buttons.find(focused)
	if index < 0:
		if side != SIDE_LEFT or focused not in [host.battle_end_turn_button, host.battle_draw_pile_button, host.battle_discard_pile_button]:
			return false
		index = count
	var step = -1 if side in [SIDE_LEFT, SIDE_TOP] else 1
	var columns = host.action_grid.columns
	var row_start = index - index % columns
	var target = index + step * columns
	var nearest = -1
	for i in range(index + step, -1 if step < 0 else count, step):
		var button = host.action_buttons[i]
		if button.disabled or not button.is_visible_in_tree():
			continue
		if side in [SIDE_LEFT, SIDE_RIGHT]:
			button.grab_focus()
			return true
		if i >= row_start and i < row_start + columns:
			continue
		# Prefer the same column, then the closest enabled card in that row.
		if nearest == -1 or absi(i - target) < absi(nearest - target):
			nearest = i
	if nearest >= 0:
		host.action_buttons[nearest].grab_focus()
	elif side in [SIDE_BOTTOM, SIDE_RIGHT]:
		host.battle_end_turn_button.grab_focus()
	elif side == SIDE_TOP:
		return false
	return true

static func _handle_semantic_input(host, event: InputEvent) -> bool:
	if not host.session_active or host.state == null or host.director == null:
		return false
	# The held button still refers to this hand until the pointer is released.
	if host.mobile_battle_drag_button_index >= 0:
		if event.is_action_pressed("game_cancel"):
			host._cancel_mobile_battle_drag()
			host.get_viewport().set_input_as_handled()
			return true
		if event.is_action_pressed("game_confirm") or event.is_action_pressed("ui_accept") or event.is_action_pressed("game_end_turn"):
			host.get_viewport().set_input_as_handled()
			return true
	if event.is_action_pressed("game_confirm") and host.story_renderer.is_revealing():
		host._complete_story_reveal()
		host.get_viewport().set_input_as_handled()
		return true
	if host.mobile_adv_panel.is_visible_in_tree() and host.story_screen_view.body_scrolls_with_page(host) and host.story_screen_view.read_page(host, event):
		host.get_viewport().set_input_as_handled()
		return true
	if event.is_action_pressed("game_context_previous"):
		if host._story_pagination_active() and host.story_paginator.has_previous():
			host._change_story_page(-1)
		else:
			host._cycle_battle_enemy_target(-1)
		host.get_viewport().set_input_as_handled()
		return true
	if event.is_action_pressed("game_context_next"):
		if host._story_pagination_active() and host.story_paginator.has_next():
			host._change_story_page(1)
		else:
			host._cycle_battle_enemy_target(1)
		host.get_viewport().set_input_as_handled()
		return true
	if host.state.phase == "battle":
		var desktop = host.battle_end_turn_button.is_visible_in_tree()
		if desktop and _navigate_hand(host, _pressed_side(event)):
			host.get_viewport().set_input_as_handled()
			return true
		if event.is_action_pressed("game_end_turn"):
			if desktop:
				# The next turn may reuse the same buttons for a different hand.
				host.get_viewport().gui_release_focus()
			host._on_mobile_battle_end_turn_pressed()
			host.get_viewport().set_input_as_handled()
			return true
	if event.is_action_pressed("game_deck"):
		host._on_deck_button_pressed()
		host.get_viewport().set_input_as_handled()
		return true
	if event.is_action_pressed("game_cancel") and host.event_choice_confirm_index >= 0 and host.mobile_event_choice_preview.panel.is_visible_in_tree():
		host._on_mobile_event_choice_back_pressed()
		host.get_viewport().set_input_as_handled()
		return true
	if event.is_action_pressed("game_cancel") and host._story_pagination_active() and host.story_paginator.has_previous():
		host._change_story_page(-1)
		host.get_viewport().set_input_as_handled()
		return true
	if event.is_action_pressed("game_confirm") or event.is_action_pressed("ui_accept"):
		# Native button activation (e.g. keypad Enter) also needs this guard.
		var button = host.get_viewport().gui_get_focus_owner()
		if (host.state.phase == "night_map" and host.night_preview.reveal_if_hidden(button)) or _reveal_option(host, button):
			host.get_viewport().set_input_as_handled()
			return true
	var accept_card = event.is_action_pressed("ui_accept") and host.get_viewport().gui_get_focus_owner() in host.mobile_battle_card_buttons
	if event.is_action_pressed("game_confirm") or accept_card:
		var focused = host.get_viewport().gui_get_focus_owner()
		if _focus_story_confirmation(host, focused):
			host.get_viewport().set_input_as_handled()
			return true
		if focused is Button and focused.is_visible_in_tree() and not focused.disabled:
			if focused in host.mobile_battle_card_buttons:
				var action_index = int(focused.get_meta("action_index", -1))
				if action_index >= 0:
					host._on_action_pressed(action_index)
			else:
				if focused == host.battle_end_turn_button:
					focused.release_focus()
				focused.pressed.emit()
			host.get_viewport().set_input_as_handled()
			return true
	return false

static func _reveal_option(host, button: Control) -> bool:
	if not host._uses_option_list() or not host._is_portrait_mock_view():
		return false
	if button not in host.action_buttons or not button.is_visible_in_tree() or button.disabled:
		return false
	var view = host.game_scroll.get_global_rect().intersection(host.get_viewport_rect())
	var rect = button.get_global_rect()
	if view.intersection(rect).size.y + 1 >= minf(view.size.y, rect.size.y):
		return false
	host.reset_scroll_frames = 0
	host.game_scroll.ensure_control_visible(button)
	_align_after_hint(host, button)
	return true

static func _align_after_hint(host, button: Control) -> void:
	# The keyboard instructions may wrap above the list on first use.
	var phase = host.state.phase
	await host.get_tree().process_frame
	if is_instance_valid(button) and button.has_focus() and host.state != null and host.state.phase == phase:
		host.game_scroll.ensure_control_visible(button)

static func _focus_story_confirmation(host, focused: Control) -> bool:
	var preview = host.mobile_event_choice_preview
	if not preview.panel.is_visible_in_tree() or focused in [preview.back_button, preview.execute_button]:
		return false
	# A touch selection has no controller focus. Its first A/Enter selects
	# the safe option without activating either button.
	preview.back_button.grab_focus()
	return true

static func restore_choice_focus(host, previous: Control) -> void:
	if previous == null or _active_overlay(host) != null:
		return
	if host.state != null and host.state.phase == "night_map":
		host.night_preview.restore_focus(previous)
		return
	# Desktop and portrait rows represent the same actions in the same order.
	var groups = [host.action_buttons, host.mobile_adv_choice_buttons, host.mobile_day_buttons]
	var index = -1
	for group in groups:
		index = group.find(previous)
		if index >= 0:
			break
	if index < 0:
		return
	# The day map and its list can both be visible as the address bar moves.
	if previous.is_visible_in_tree() and previous.focus_mode != Control.FOCUS_NONE and not previous.disabled:
		previous.grab_focus()
		return
	for group in groups:
		if index < group.size() and group[index].is_visible_in_tree() and group[index].focus_mode != Control.FOCUS_NONE and not group[index].disabled:
			group[index].grab_focus()
			return

static func ensure_phase_focus(host) -> void:
	if not host.input_mode_manager.uses_focus_navigation():
		return
	var focused = host.get_viewport().gui_get_focus_owner()
	var overlay = _active_overlay(host)
	if overlay != null:
		if focused == null or not overlay.is_ancestor_of(focused):
			_focus_dialog(host, overlay)
		return
	if not host.session_active:
		return
	if _focus_story_confirmation(host, focused):
		return
	if focused is Control and focused.is_visible_in_tree() and focused.focus_mode != Control.FOCUS_NONE:
		if not (focused is BaseButton) or not focused.disabled:
			return
	var candidates = []
	if host.state != null and host.state.phase == "battle":
		if host.battle_end_turn_button.is_visible_in_tree():
			candidates.append_array(host.action_buttons)
			candidates.append(host.battle_end_turn_button)
		else:
			candidates.append_array(host.mobile_battle_card_buttons)
			candidates.append(host.mobile_battle_end_turn_button)
	elif host.state != null and host.state.phase == "night_map" and host.mobile_night_panel.is_visible_in_tree():
		candidates.append_array(host.mobile_night_buttons)
	elif host.state != null and host.state.phase == "day" and host.mobile_day_panel.is_visible_in_tree():
		candidates.append_array(host.mobile_day_buttons)
	else:
		candidates.append_array(host.mobile_adv_choice_buttons)
		candidates.append_array(host.action_buttons)
	for candidate in candidates:
		if candidate is Control and candidate.is_visible_in_tree() and candidate.focus_mode != Control.FOCUS_NONE:
			if not (candidate is BaseButton) or not candidate.disabled:
				candidate.grab_focus()
				return

static func _handle_main_touch_scroll(host, event: InputEvent) -> bool:
	if host.game_scroll == null or not host.game_scroll.is_visible_in_tree():
		_reset_main_touch_scroll(host)
		return false
	if host.event_preview_text_scroll_active or host.deck_preview_text_scroll_active or host.mobile_battle_drag_button_index >= 0:
		_reset_main_touch_scroll(host)
		return false
	if event is InputEventScreenTouch:
		if event.pressed:
			if not host.game_scroll.get_global_rect().has_point(event.position):
				return false
			host.main_touch_scroll_index = event.index
			host.main_touch_scroll_start_pointer = event.position
			host.main_touch_scroll_start_value = host.game_scroll.scroll_vertical
			host.main_touch_scroll_dragging = false
			return false
		if event.index != host.main_touch_scroll_index:
			return false
		var consumed = host.main_touch_scroll_dragging
		_reset_main_touch_scroll(host)
		if consumed:
			# Consuming the release prevents the child map from seeing it.
			if host.mobile_night_scroll_touch_index == event.index:
				host.mobile_night_scroll_touch_index = -1
			host.get_viewport().set_input_as_handled()
		return consumed
	if event is InputEventScreenDrag and event.index == host.main_touch_scroll_index:
		var drag_delta = event.position - host.main_touch_scroll_start_pointer
		if not host.main_touch_scroll_dragging:
			if absf(drag_delta.y) < host.TOUCH_SCROLL_THRESHOLD or absf(drag_delta.y) <= absf(drag_delta.x):
				return false
			host.main_touch_scroll_dragging = true
			# The page can scroll in canvas units before the gesture crosses
			# the button's threshold in display pixels. Cancel its click now.
			var scrolling_page = host.game_scroll.get_v_scroll_bar().is_visible_in_tree()
			if host.card_touch.finger == event.index and (scrolling_page or host._story_phase_supported() or host._uses_option_list()):
				host.card_touch.cancel()
		host.game_scroll.scroll_vertical = host.main_touch_scroll_start_value - int(drag_delta.y)
		host.get_viewport().set_input_as_handled()
		return true
	return false

static func _reset_main_touch_scroll(host) -> void:
	host.main_touch_scroll_index = -1
	host.main_touch_scroll_dragging = false
