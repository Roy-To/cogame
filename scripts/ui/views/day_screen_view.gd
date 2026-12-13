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
	host.mobile_day_message_panel.visible = landscape_pixel
	host._layout_mobile_day_actions()
	for i in range(host.mobile_day_buttons.size()):
		var button = host.mobile_day_buttons[i]
		if i >= host.current_actions.size():
			button.visible = false
			continue
		var item = host._ensure_dict(host.current_actions[i])
		var title = str(item.get("label", "行動")).get_slice("\n", 0)
		if not landscape_pixel and host._is_loop2_plus():
			# The row under the picture has the full place name.
			title = {"walk": "散策", "chores": "手伝い", "shop": "ノート", "book": "本棚"}.get(item.arg, title)
		button.tooltip_text = str(item.get("tooltip", ""))
		button.disabled = bool(item.get("disabled", false))
		button.visible = true
		if host.state.day_actions_used.has(str(item.get("arg", ""))):
			button.text = "%s\n選択済み" % title if landscape_pixel else "%s\n選択済" % title
		elif button.disabled:
			button.text = "%s\n未解放" % title
		else:
			button.text = "◆ %s" % title if landscape_pixel else title
	if host.mobile_day_message_text != null:
		host.mobile_day_message_text.text = host._mobile_day_message()

# Both maps use the same left-to-right action order. Keep each target within
# its landmark's horizontal extent in the original 320-pixel artwork.
const HOME_EDGES = [0, 68, 131, 213, 263, 320]
const WARD_EDGES = [0, 65, 126, 194, 258, 320]

func layout(host) -> void:
	var landscape = host._use_landscape_pixel_day()
	var panel_size = host.mobile_day_panel.size
	if panel_size.x <= 0 or panel_size.y <= 0:
		return
	var map_bounds = Rect2(0, 0, panel_size.x, 790)
	var message_bounds = Rect2(0, 792, panel_size.x, 208)
	if landscape:
		var hud = host.landscape_day_hud.get("panel")
		if hud != null:
			hud.position = Vector2(8, 8)
			hud.size = Vector2(panel_size.x - 16, 84)
		var top = hud.position.y + hud.size.y if hud != null else 92.0
		message_bounds = Rect2(8, panel_size.y - 150, panel_size.x - 16, 142)
		map_bounds = Rect2(8, top, panel_size.x - 16, maxf(0, message_bounds.position.y - top - 8))
	for map in [host.mobile_day_home_map_rect, host.mobile_day_map_rect]:
		map.anchor_right = 0
		map.position = map_bounds.position
		map.size = map_bounds.size
	host.mobile_day_message_panel.anchor_right = 0
	host.mobile_day_message_panel.position = message_bounds.position
	host.mobile_day_message_panel.size = message_bounds.size
	var edges = WARD_EDGES if host._is_loop2_plus() else HOME_EDGES
	var pixels = maxf(0.25, float(host.get_window().size.x) / host.get_viewport_rect().size.x)
	var scale = float(host.settings.get("text_scale", 1.0))
	for i in range(host.mobile_day_buttons.size()):
		var button = host.mobile_day_buttons[i]
		var left = map_bounds.size.x * edges[i] / 320.0
		var right = map_bounds.size.x * edges[i + 1] / 320.0
		button.position = map_bounds.position + Vector2(left + 2, map_bounds.size.y * 0.12)
		button.size = Vector2(maxf(0, right - left - 4), map_bounds.size.y * 0.76)
		# Keep the longest line (three glyphs) together on the narrow desk.
		var fit = floorf((button.size.x - 10) / (3 * scale))
		host._set_ui_font(button, 22 if landscape else minf(fit, 13 / pixels))
