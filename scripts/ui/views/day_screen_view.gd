extends RefCounted
class_name DayScreenView

func render(host) -> void:
	if host.mobile_day_panel == null:
		return
	var landscape_pixel = host._use_landscape_pixel_day()
	var active = (host._is_portrait_mock_view() or landscape_pixel) and host.state != null and host.state.phase == "day"
	if host.mobile_day_home_map_rect != null:
		host.mobile_day_home_map_rect.visible = active and not host._is_loop2_plus()
	if host.mobile_day_map_rect != null:
		host.mobile_day_map_rect.visible = active and host._is_loop2_plus()
	if not active:
		host._hide_landscape_pixel_hud(host.landscape_day_hud)
		for button in host.mobile_day_buttons:
			button.visible = false
		return
	if landscape_pixel:
		host._update_landscape_pixel_hud(host.landscape_day_hud, "DAY // 自宅内行動" if host._is_tutorial_loop() else "DAY // 病棟内行動")
	else:
		host._hide_landscape_pixel_hud(host.landscape_day_hud)
	host._layout_mobile_day_actions()
	for i in range(host.mobile_day_buttons.size()):
		var button = host.mobile_day_buttons[i]
		if i >= host.current_actions.size():
			button.visible = false
			continue
		var item = host._ensure_dict(host.current_actions[i])
		var label = str(item.get("label", "行動"))
		var label_lines = label.split("\n", false)
		var visual = host._ensure_dict(host.mobile_day_button_visuals[i])
		var environment_hotspot = true
		visual["root"].visible = not environment_hotspot
		visual["label"].visible = not environment_hotspot
		visual["label"].text = label_lines[0] if not label_lines.is_empty() else label
		visual["icon"].texture = null if environment_hotspot else host._action_button_texture(item)
		button.text = label_lines[0] if environment_hotspot and not label_lines.is_empty() else label if environment_hotspot else ""
		button.tooltip_text = str(item.get("tooltip", ""))
		button.disabled = bool(item.get("disabled", false))
		button.visible = true
		var used = host.state.day_actions_used.has(str(item.get("arg", "")))
		host._style_day_action_icon_button(button, button.disabled, used, environment_hotspot)
		visual["icon"].modulate = Color(1, 1, 1, 0.42 if button.disabled or used else 1.0)
		visual["label"].modulate = Color(1, 1, 1, 0.58 if button.disabled or used else 1.0)
		button.modulate = Color.WHITE
	if host.mobile_day_message_text != null:
		host.mobile_day_message_text.text = host._mobile_day_message()
