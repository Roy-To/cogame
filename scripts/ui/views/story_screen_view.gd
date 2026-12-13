extends RefCounted
class_name StoryScreenView

func render(host) -> void:
	if host.mobile_adv_panel == null:
		return
	var landscape_pixel = host._use_landscape_pixel_story()
	var active = (host._is_portrait_mock_view() or landscape_pixel) and host._story_phase_supported()
	if not active:
		host._hide_landscape_pixel_hud(host.landscape_adv_hud)
		for button in host.mobile_adv_choice_buttons:
			button.visible = false
		return
	# Cap magnification at the 320px phone layout. A minimized window or a
	# 64px headless surface must not turn each button into a full page.
	var pixels = maxf(320.0, host.get_window().size.x) / host.get_viewport_rect().size.x
	if landscape_pixel:
		var phase_title = {"event": "EVENT", "memory_choice": "MEMORY", "final_choice": "FINAL CHOICE", "ended": "ENDING"}.get(host.state.phase, "STORY")
		host._update_landscape_pixel_hud(host.landscape_adv_hud, "%s // %s" % [phase_title, host._scene_title()])
		host.mobile_adv_panel.custom_minimum_size = Vector2(0, maxf(560.0, host.get_viewport_rect().size.y - 16.0))
		host._apply_panel_style(host.mobile_adv_panel, Color("081923", 0.96), Color("18d8e6"), 0)
	else:
		host._hide_landscape_pixel_hud(host.landscape_adv_hud)
		host._apply_panel_style(host.mobile_adv_panel, Color("0a2932", 0.94), Color("18d8e6"), 10)
		host.mobile_adv_panel.get_theme_stylebox("panel").set_content_margin_all(ceilf(10.0 / pixels))
	_layout_text(host, landscape_pixel, pixels)
	var confirming = host.mobile_event_choice_preview.panel.visible
	if host.mobile_adv_title_label != null:
		host.mobile_adv_title_label.visible = not landscape_pixel and not confirming
		host.mobile_adv_title_label.text = host._scene_title()
	# Make room for the confirmation and any full-size reward card.
	if host.mobile_adv_body_text != null:
		host.mobile_adv_body_text.visible = not confirming
		var text = body_text(host)
		if not landscape_pixel and (confirming or text != host.mobile_adv_body_text.text):
			host.game_scroll.scroll_vertical = 0
		host.mobile_adv_body_text.text = text
		host.mobile_adv_body_text.visible_characters = host.story_renderer.visible_character_count() if host._story_presentation_active() else -1
	if confirming:
		if host.input_mode_manager.uses_focus_navigation():
			host.mobile_event_choice_preview.back_button.grab_focus()
		if landscape_pixel:
			host._configure_choice_rows(host.mobile_adv_choice_buttons, host.mobile_adv_choice_rows, 0)
			return
		reveal_button(host, host.mobile_event_choice_preview.execute_button)
	for i in range(host.mobile_adv_choice_buttons.size()):
		var button = host.mobile_adv_choice_buttons[i]
		if i >= host.current_actions.size():
			button.visible = false
			continue
		var item = host._ensure_dict(host.current_actions[i])
		var action_label = str(item.get("label", "選択"))
		var is_cancel_action = str(item.get("cmd", "")) == "cancel_day_action"
		var is_selected = ["event", "memory_choice", "final_choice"].has(host.state.phase) and i == host.event_choice_confirm_index
		if landscape_pixel:
			if is_cancel_action:
				button.text = "◀ 戻る　%s" % action_label
			elif is_selected:
				button.text = "✓ 選択中　%s" % action_label
			else:
				button.text = action_label
		else:
			button.text = action_label
		button.icon = host._action_button_texture(item)
		var icon_max_width = int(item.get("icon_max_width", 0))
		button.remove_theme_constant_override("icon_max_width")
		if icon_max_width > 0:
			button.add_theme_constant_override("icon_max_width", icon_max_width)
		button.expand_icon = false
		button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if str(item.get("cmd", "")) == "memory" else CanvasItem.TEXTURE_FILTER_NEAREST
		button.disabled = bool(item.get("disabled", false))
		button.tooltip_text = str(item.get("tooltip", ""))
		button.visible = true
		host._style_button(button, "memory" if is_selected else str(item.get("tone", "event")))
		_font(host, button, 18 if landscape_pixel else 14.0 / pixels)
		button.custom_minimum_size.y = 72 if landscape_pixel else ceilf(48.0 / pixels)
	host._configure_choice_rows(host.mobile_adv_choice_buttons, host.mobile_adv_choice_rows, mini(host.current_actions.size(), host.mobile_adv_choice_buttons.size()))

# Automatic follow_focus would jump over a long page as soon as the first
# button is reused. Scroll on deliberate navigation, never on text reveal.
func read_page(host, event: InputEvent) -> bool:
	var up = event.is_action_pressed("ui_up", true)
	var down = event.is_action_pressed("ui_down", true)
	var accept = event.is_action_pressed("game_confirm") or event.is_action_pressed("ui_accept")
	if not up and not down and not accept:
		return false
	var focused = host.get_viewport().gui_get_focus_owner()
	var index = host.mobile_adv_choice_buttons.find(focused)
	if index < 0:
		return false
	var scroll = host.game_scroll
	var viewport = scroll.get_global_rect()
	var rect = focused.get_global_rect()
	if down and rect.end.y > viewport.end.y:
		scroll.scroll_vertical += ceili(minf(rect.end.y - viewport.end.y, viewport.size.y * 0.8))
		return true
	if (accept or down) and (rect.end.y > viewport.end.y or (rect.position.y < viewport.position.y and rect.size.y <= viewport.size.y)):
		scroll.ensure_control_visible(focused)
		return true
	if accept:
		return false
	# Godot's directional search skips rows outside the scroll window.
	var step = -1 if up else 1
	index += step
	while index >= 0 and index < host.mobile_adv_choice_buttons.size():
		var target = host.mobile_adv_choice_buttons[index]
		if target.is_visible_in_tree() and not target.disabled:
			target.grab_focus()
			scroll.ensure_control_visible(target)
			return true
		index += step
	if up and scroll.scroll_vertical > 0:
		scroll.scroll_vertical = maxi(0, scroll.scroll_vertical - floori(scroll.size.y * 0.8))
		return true
	return false

func reveal_button(host, button: Button) -> void:
	# Wait for the confirmation or the restored story to finish wrapping.
	await host.get_tree().process_frame
	if is_instance_valid(host) and host._is_portrait_mock_view() and button.is_visible_in_tree():
		host.game_scroll.ensure_control_visible(button)

func _layout_text(host, landscape: bool, pixels: float) -> void:
	var body = host.mobile_adv_body_text
	# Lay out the whole page before revealing it. In portrait the outer
	# ScrollContainer owns scrolling, including the page number and actions.
	body.visible_characters_behavior = TextServer.VC_CHARS_BEFORE_SHAPING if landscape else TextServer.VC_CHARS_AFTER_SHAPING
	body.fit_content = not landscape
	body.scroll_active = landscape
	body.custom_minimum_size.y = 170 if landscape else ceilf(120.0 / pixels)
	_font(host, host.mobile_adv_title_label, 22 if landscape else 18.0 / pixels)
	_font(host, body, 22 if landscape else 15.0 / pixels, "normal_font_size")
	var preview = host.mobile_event_choice_preview
	_font(host, preview.effect_label, 18 if landscape else 13.0 / pixels)
	_font(host, preview.hint, 15 if landscape else 12.0 / pixels)
	if not landscape and preview.card_detail.visible:
		_font(host, preview.card_detail, 12.0 / pixels)
		preview.card.custom_minimum_size = Vector2(78, 104) / pixels
	for button in [preview.back_button, preview.execute_button]:
		_font(host, button, 12 if landscape else 13.0 / pixels)
		button.custom_minimum_size.y = 58 if landscape else ceilf(46.0 / pixels)

func _font(host, node: Control, points: float, key: String = "font_size") -> void:
	node.set_meta(host.ACCESSIBILITY_FONT_SIZE_KEYS[key], roundi(points))
	host._apply_accessibility_to_node(node, float(host.settings.get("text_scale", 1.0)))

func body_text(host) -> String:
	if host.state == null or host.director == null:
		return ""
	host._sync_story_paginator()
	if host._story_presentation_active():
		return host.story_renderer.current_text()
	match host.state.phase:
		"event":
			return host.director.narrative_text()
		"memory_choice":
			return host._memory_choice_detail_text()
		"final_choice":
			return host.state.last_message
		"ended":
			return "%s\n\n結末本文\n\n%s" % [host._ending_result_detail(), host.state.ending_text]
	return host.state.last_message
