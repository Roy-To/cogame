extends RefCounted

const ResponsiveLayout = preload("res://scripts/ui/layout/responsive_layout.gd")
const NEXT_COLOR = Color("ffdc80")
const PATH_COLOR = Color("79ebdf")
const DIM = Color(0.8, 0.85, 0.94, 0.48)

var host
var candidate := -1
var reachable := {}
var source: Button
var desktop_nodes := {}
var portrait_hint: Label
var legend := ""

func _init(scene) -> void:
	host = scene

# Use only the visible graph. A common destination does not make its other
# incoming paths reachable from the selected branch.
static func trace(nodes: Array, start: int) -> Dictionary:
	var found = {}
	var pending = [start]
	while not pending.is_empty():
		var index = int(pending.pop_back())
		if index < 0 or index >= nodes.size() or found.has(index):
			continue
		found[index] = true
		pending.append_array(nodes[index].get("next", []))
	return found

func bind_buttons() -> void:
	portrait_hint = Label.new()
	legend = host.landscape_night_hud.route_guide.text
	portrait_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait_hint.add_theme_font_size_override("font_size", 25)
	portrait_hint.add_theme_color_override("font_color", NEXT_COLOR)
	var panel = StyleBoxFlat.new()
	panel.bg_color = Color("061521", 0.96)
	panel.border_color = Color("846c45")
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(10)
	panel.content_margin_left = 16
	panel.content_margin_right = 16
	panel.content_margin_top = 4
	panel.content_margin_bottom = 4
	portrait_hint.add_theme_stylebox_override("normal", panel)
	portrait_hint.hide()
	host.mobile_night_panel.add_child(portrait_hint)
	host.game_scroll.get_v_scroll_bar().value_changed.connect(_position_portrait_hint.unbind(1), CONNECT_DEFERRED)
	for button in host.mobile_night_buttons + host.action_buttons:
		_bind(button)

func register_node(button: Button, index: int, enabled: bool) -> void:
	desktop_nodes[index] = button
	if enabled:
		button.set_meta("route_index", index)
		_bind(button)

func _bind(button: Button) -> void:
	button.mouse_entered.connect(_hover.bind(button))
	button.button_down.connect(_show.bind(button))
	button.focus_entered.connect(_focus.bind(button))
	button.mouse_exited.connect(_leave.bind(button))
	button.focus_exited.connect(_leave.bind(button))

func _hover(button: Button) -> void:
	# A touch release can synthesize mouse-enter after rotation. Touch
	# previews start on button-down and end when the gesture is canceled.
	if host.input_mode_manager.mode != host.input_mode_manager.MODE_TOUCH:
		_show(button)

func _focus(button: Button) -> void:
	if host.input_mode_manager.uses_focus_navigation():
		_show(button)
		if source == button:
			# A wheel event in the same frame can still be moving the canvas.
			await button.get_tree().process_frame
			if is_instance_valid(button) and button.has_focus() and source == button:
				reveal_if_hidden(button)

func _route_index(button: Control) -> int:
	if button == null:
		return -1
	if button.has_meta("route_index"):
		return int(button.get_meta("route_index"))
	var slot = host.action_buttons.find(button)
	if slot >= 0 and slot < host.current_actions.size() and host.current_actions[slot].cmd == "night_node":
		return int(host.current_actions[slot].arg)
	return -1

func restore_focus(previous: Control) -> void:
	var index = _route_index(previous)
	if index < 0 or not host.input_mode_manager.uses_focus_navigation():
		return
	# The desktop lists only available choices. The map includes every node.
	var buttons = host.mobile_night_buttons if host.mobile_night_panel.is_visible_in_tree() else host.action_buttons
	for button in buttons:
		if button.is_visible_in_tree() and not button.disabled and _route_index(button) == index:
			if button.has_focus():
				_focus(button)
			else:
				button.grab_focus()
			return

func reveal_if_hidden(button: Control) -> bool:
	if _route_index(button) < 0 or not button.is_visible_in_tree() or button.disabled:
		return false
	var hidden = false
	for scroll in [host.action_scroll, host.mobile_night_scroll, host.game_scroll]:
		if not scroll.is_ancestor_of(button):
			continue
		var visible = scroll.get_global_rect().intersection(host.get_viewport_rect())
		if not visible.encloses(button.get_global_rect()):
			host.reset_scroll_frames = 0
			scroll.ensure_control_visible(button)
			hidden = true
	return hidden

func _show(button: Button) -> void:
	if host.state == null or host.state.phase != "night_map" or not button.is_visible_in_tree() or button.disabled:
		return
	if host.mobile_night_scroll_drag_moved and (host.mobile_night_scroll_dragging or host.mobile_night_scroll_touch_index >= 0):
		return
	var index = _route_index(button)
	if not host._available_route_indices().has(index):
		return
	source = button
	candidate = index
	reachable = trace(host.state.night_nodes, candidate)
	redraw()

func _leave(button: Button) -> void:
	if source == button and host.state != null and host.state.phase == "night_map":
		clear()

func clear() -> void:
	if candidate < 0:
		return
	source = null
	candidate = -1
	reachable.clear()
	if host.state != null and host.state.phase == "night_map":
		redraw()

func reset() -> void:
	# The command may already have replaced the map. The next render restores
	# the node and line styles without touching the old indices.
	source = null
	candidate = -1
	reachable.clear()
	desktop_nodes.clear()
	portrait_hint.hide()
	host.landscape_night_hud.route_guide.text = legend_text()
	host.landscape_night_hud.route_guide.modulate = Color.WHITE

func legend_text() -> String:
	if not ResponsiveLayout.small_landscape(host):
		return legend
	var scrolls = host.mobile_night_canvas.custom_minimum_size.x > host.mobile_night_scroll.size.x + 1
	var key = "▶ 移動可　◆ 現在地　✓ 通過済み" if host.get_window().size.x >= 680 else "▶ 移動可　◆ 現在地"
	return key + ("　左右にスワイプ" if scrolls else "　押すと分岐を表示・離すと移動")

func summary() -> String:
	var nodes = host.state.night_nodes
	var current = nodes[candidate]
	var options = []
	for value in current.get("next", []):
		var index = int(value)
		if reachable.has(index):
			options.append(str(nodes[index].get("label", "?")))
	var name = str(current.get("label", "?"))
	if options.is_empty():
		return "%s　｜　この夜の終点" % name
	if host._use_landscape_pixel_night_map() and ResponsiveLayout.small_landscape(host):
		return "次　▶　" + " ／ ".join(options)
	return "%sの次　▶　%s　｜　この先の候補 %dマス" % [name, " ／ ".join(options), reachable.size() - 1]

func portrait_size() -> Vector2:
	var units = host.get_viewport_rect().size.x / maxf(320, host.get_window().size.x)
	return host.MOBILE_NIGHT_NODE_SIZE.max((Vector2(62, 56) * units).ceil())

func layout_node(visual: Dictionary, node: Dictionary, portrait: bool) -> void:
	visual.label.visible = true
	if not portrait and host.night_map_layout.compact:
		host.night_map_layout.fit_compact_node(host, visual)
		return
	visual.root.offset_top = host.MOBILE_NIGHT_NODE_ICON_TOP
	visual.label.offset_left = 5
	visual.label.offset_top = 0
	visual.label.offset_right = -5
	visual.label.offset_bottom = -5
	var units = host.get_viewport_rect().size.x / maxf(320, host.get_window().size.x)
	var icon = maxf(host.MOBILE_NIGHT_NODE_ICON_SIZE, roundf(27 * units)) if portrait else host.MOBILE_NIGHT_NODE_ICON_SIZE
	visual.root.offset_left = -icon * 0.5
	visual.root.offset_right = icon * 0.5
	visual.root.offset_bottom = host.MOBILE_NIGHT_NODE_ICON_TOP + icon
	var label = visual.label
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	if not portrait:
		host._set_ui_font(label, 13)
		return
	label.text = str(node.get("label", host._route_node_short_label(node)))
	var points = maxi(16, roundi(12 * units))
	var available = portrait_size().x - 12
	var font = label.get_theme_font("font")
	var scale = float(host.settings.get("text_scale", 1.0))
	while points > 1 and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(points * scale)).x > available:
		points -= 1
	host._set_ui_font(label, points)

func _position_portrait_hint() -> void:
	if not portrait_hint.visible or not is_instance_valid(source):
		return
	# Stay next to the inspected row, even near the bottom of a short viewport.
	var row = source.get_global_rect()
	var panel = host.mobile_night_panel.get_global_rect()
	var area = host.game_scroll.get_global_rect().intersection(panel)
	var y = row.end.y + 8.0
	if y + portrait_hint.size.y > area.end.y:
		y = row.position.y - portrait_hint.size.y - 8.0
	portrait_hint.position = Vector2((panel.size.x - portrait_hint.size.x) * 0.5, y - panel.position.y)

func redraw() -> void:
	var active = candidate >= 0
	var hint = summary() if active else ""
	var pixel = host._use_landscape_pixel_night_map()
	var portrait = host._is_portrait_mock_view()
	var guide = host.landscape_night_hud.route_guide
	guide.text = hint if active and pixel else legend_text()
	guide.modulate = NEXT_COLOR if active else Color.WHITE
	portrait_hint.visible = active and portrait
	if portrait_hint.visible:
		var units = host.get_viewport_rect().size.x / maxf(320, host.get_window().size.x)
		portrait_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		portrait_hint.custom_minimum_size.x = host.mobile_night_panel.size.x - 24
		# Set the wrapping width before measuring the first visible line.
		# Otherwise a hidden Label can reserve one row per character.
		portrait_hint.size.x = portrait_hint.custom_minimum_size.x
		host._set_ui_font(portrait_hint, maxf(18, 12 * units))
		portrait_hint.text = hint
		# Reflow before reset_size reads the cached height after rotation.
		portrait_hint.get_line_count()
		portrait_hint.reset_size()
		_position_portrait_hint()
	if not active or (not pixel and not portrait):
		host.scene_detail_text.text = hint if active else host._scene_detail()
		host._refresh_input_prompt()
		for index in desktop_nodes:
			var button = desktop_nodes[index]
			if not is_instance_valid(button) or index >= host.state.night_nodes.size():
				continue
			var on_path = reachable.has(index)
			button.modulate = DIM if active and button.disabled and not on_path else Color.WHITE
			var style = host._route_node_visual(index, host.state.night_nodes[index])
			host._apply_route_button_style(button, Color("184948") if on_path and button.disabled else style.fill, PATH_COLOR if on_path else style.edge)
		if not pixel and not portrait:
			return
	for line in host.mobile_night_lines:
		if not line.visible or not line.has_meta("night_edge"):
			continue
		var edge = line.get_meta("night_edge")
		var immediate = edge.from == candidate or (edge.to == candidate and edge.state == 2)
		if active and (immediate or reachable.has(edge.from)):
			line.default_color = NEXT_COLOR if immediate else PATH_COLOR
			line.width = (6.0 if immediate else 4.0) if pixel else (16.0 if immediate else 12.0)
			if pixel and host.night_map_layout.compact:
				line.width = host.night_map_layout.units * (3.5 if immediate else 2.5)
		else:
			line.default_color = edge.color * DIM if active and edge.state != 1 else edge.color
			line.width = edge.width
	for index in range(host.mobile_night_buttons.size()):
		var button = host.mobile_night_buttons[index]
		if not button.visible or not button.has_meta("night_color"):
			continue
		var visual = host.mobile_night_button_visuals[index]
		var base = button.get_meta("night_color")
		var accent = NEXT_COLOR if candidate == index else PATH_COLOR
		var on_path = reachable.has(index)
		var color = accent if on_path else (base * DIM if active and base == host.NIGHT_NODE_FUTURE_COLOR else base)
		visual.icon.modulate = color
		visual.label.modulate = color
		if pixel and button.disabled and base == host.NIGHT_NODE_FUTURE_COLOR:
			var node = host.state.night_nodes[index]
			var branch = ""
			if on_path and node.get("next", []).size() > 1:
				branch = "◇ " if host.night_map_layout.compact else "◇ 分岐\n"
			visual.label.text = branch + str(node.get("label", host._route_node_short_label(node)))
