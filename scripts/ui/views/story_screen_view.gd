extends RefCounted
class_name StoryScreenView

const ResponsiveLayout = preload("res://scripts/ui/layout/responsive_layout.gd")

var columns: BoxContainer
var reading: PanelContainer
var space: Control
var choices: VBoxContainer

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
	var split = landscape_pixel and ResponsiveLayout.small_landscape(host)
	var confirming = host.mobile_event_choice_preview.panel.visible
	var phone = not landscape_pixel or split
	_layout_page(host, landscape_pixel, split, confirming, pixels)
	if host.mobile_adv_title_label != null:
		host.mobile_adv_title_label.visible = phone and not confirming
		host.mobile_adv_title_label.text = host._scene_title()
		host.mobile_adv_title_label.modulate = host.GOLD if phone else host.TEXT_MAIN
		if phone:
			host.mobile_adv_title_label.text = {"memory_choice": "記憶の選択", "final_choice": "最後の選択", "ended": "結末"}.get(host.state.phase, host.mobile_adv_title_label.text)
	# Make room for the confirmation and any full-size reward card.
	if host.mobile_adv_body_text != null:
		host.mobile_adv_body_text.visible = not confirming
		var text = body_text(host)
		if phone and (confirming or text != host.mobile_adv_body_text.text):
			host.game_scroll.scroll_vertical = 0
		host.mobile_adv_body_text.text = text
		host.mobile_adv_body_text.visible_characters = host.story_renderer.visible_character_count() if host._story_presentation_active() else -1
	if confirming:
		if host.input_mode_manager.uses_focus_navigation():
			host.mobile_event_choice_preview.back_button.grab_focus()
		if phone:
			reveal_button(host, host.mobile_event_choice_preview.execute_button)
		if landscape_pixel:
			host._configure_choice_rows(host.mobile_adv_choice_buttons, host.mobile_adv_choice_rows, 0)
			return
	_render_choices(host, phone, split, pixels)

func _layout_page(host, landscape_pixel: bool, split: bool, confirming: bool, pixels: float) -> void:
	var phone = not landscape_pixel or split
	columns.vertical = not split
	space.visible = not landscape_pixel and not confirming
	host.mobile_adv_panel.size_flags_vertical = Control.SIZE_FILL if landscape_pixel else Control.SIZE_EXPAND_FILL
	columns.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END if split else Control.SIZE_EXPAND_FILL
	# When the right column overflows, show the opening line before the
	# user starts scrolling. Keep both columns anchored near the bottom.
	reading.size_flags_vertical = Control.SIZE_FILL
	if landscape_pixel:
		reading.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if split else Control.SIZE_EXPAND_FILL
	choices.size_flags_vertical = Control.SIZE_SHRINK_END if split else Control.SIZE_FILL
	columns.visible = not (confirming and landscape_pixel)
	reading.visible = not confirming
	choices.size_flags_stretch_ratio = 0.86 if split else 1.0
	if landscape_pixel:
		var phase_title = {"event": "EVENT", "memory_choice": "MEMORY", "final_choice": "FINAL CHOICE", "ended": "ENDING"}.get(host.state.phase, "STORY")
		host._update_landscape_pixel_hud(host.landscape_adv_hud, "%s // %s" % [phase_title, host._scene_title()])
		host.mobile_adv_panel.custom_minimum_size = Vector2(0, maxf(560.0, host.get_viewport_rect().size.y - 16.0))
	else:
		host._hide_landscape_pixel_hud(host.landscape_adv_hud)
	if phone:
		var margin = StyleBoxEmpty.new()
		margin.set_content_margin_all(ceilf(5 / pixels))
		host.mobile_adv_panel.add_theme_stylebox_override("panel", margin)
		host._apply_panel_style(reading, Color("081526", 0.92), Color("7795ac"), ceili(6 / pixels))
		var style = reading.get_theme_stylebox("panel")
		style.set_content_margin_all(ceilf(11 / pixels))
		style.border_width_left = ceili(3 / pixels)
		columns.add_theme_constant_override("separation", ceili(9 / pixels))
		choices.add_theme_constant_override("separation", ceili(6 / pixels))
	else:
		host._apply_panel_style(host.mobile_adv_panel, Color("081923", 0.96), Color("18d8e6"), 0)
		reading.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		columns.add_theme_constant_override("separation", 10)
		choices.add_theme_constant_override("separation", 10)
	_layout_text(host, not phone, pixels)

func _render_choices(host, phone: bool, split: bool, pixels: float) -> void:
	for i in range(host.mobile_adv_choice_buttons.size()):
		var button = host.mobile_adv_choice_buttons[i]
		if i >= host.current_actions.size():
			button.visible = false
			continue
		var item = host._ensure_dict(host.current_actions[i])
		var action_label = str(item.get("label", "選択"))
		if split and item.get("cmd") == "memory" and action_label.contains("\n"):
			# Keep the forecast alongside the choice. The full narrative
			# subtitle remains in the confirmation, above the rules.
			action_label = action_label.get_slice(" / ", 0) + "\n" + action_label.get_slice("\n", 1)
		var is_cancel_action = str(item.get("cmd", "")) == "cancel_day_action"
		var is_selected = ["event", "memory_choice", "final_choice"].has(host.state.phase) and i == host.event_choice_confirm_index
		if not phone:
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
		_font(host, button, 14.0 / pixels if phone else 18)
		button.custom_minimum_size.y = ceilf(48.0 / pixels) if phone else 72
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
	var preview = host.mobile_event_choice_preview
	var confirming = preview.panel.is_visible_in_tree() and focused in [preview.back_button, preview.execute_button]
	if index < 0 and not (accept and confirming):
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
	if is_instance_valid(host) and body_scrolls_with_page(host) and button.is_visible_in_tree():
		host.game_scroll.ensure_control_visible(button)

func body_scrolls_with_page(host) -> bool:
	return host._is_portrait_mock_view() or ResponsiveLayout.small_landscape(host)

func _layout_text(host, landscape: bool, pixels: float) -> void:
	var body = host.mobile_adv_body_text
	# Lay out the whole page before revealing it. In portrait the outer
	# ScrollContainer owns scrolling, including the page number and actions.
	body.visible_characters_behavior = TextServer.VC_CHARS_BEFORE_SHAPING if landscape else TextServer.VC_CHARS_AFTER_SHAPING
	body.fit_content = not landscape
	body.scroll_active = landscape
	body.custom_minimum_size.y = 170 if landscape else ceilf(56.0 / pixels)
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
