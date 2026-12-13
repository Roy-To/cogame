extends RefCounted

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
	portrait_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	portrait_hint.add_theme_constant_override("outline_size", 6)
	portrait_hint.hide()
	host.mobile_night_panel.add_child(portrait_hint)
	for i in range(host.mobile_night_buttons.size()):
		_bind(host.mobile_night_buttons[i], i)
	for i in range(host.action_buttons.size()):
		_bind(host.action_buttons[i], i, true)

func register_node(button: Button, index: int, enabled: bool) -> void:
	desktop_nodes[index] = button
	if enabled:
		_bind(button, index)

func _bind(button: Button, index: int, action := false) -> void:
	button.mouse_entered.connect(_show.bind(button, index, action))
	button.button_down.connect(_show.bind(button, index, action))
	button.focus_entered.connect(_focus.bind(button, index, action))
	button.mouse_exited.connect(_leave.bind(button))
	button.focus_exited.connect(_leave.bind(button))

func _focus(button: Button, index: int, action: bool) -> void:
	if host.input_mode_manager.uses_focus_navigation():
		_show(button, index, action)

func _show(button: Button, index: int, action: bool) -> void:
	if host.state == null or host.state.phase != "night_map" or not button.is_visible_in_tree() or button.disabled:
		return
	if host.mobile_night_scroll_drag_moved and (host.mobile_night_scroll_dragging or host.mobile_night_scroll_touch_index >= 0):
		return
	if action:
		if index >= host.current_actions.size() or host.current_actions[index].cmd != "night_node":
			return
		index = int(host.current_actions[index].arg)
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
	host.landscape_night_hud.route_guide.text = legend
	host.landscape_night_hud.route_guide.modulate = Color.WHITE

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
	return "%sの次　▶　%s　｜　この先の候補 %dマス" % [name, " ／ ".join(options), reachable.size() - 1]

func redraw() -> void:
	var active = candidate >= 0
	var hint = summary() if active else ""
	var pixel = host._use_landscape_pixel_night_map()
	var portrait = host._is_portrait_mock_view()
	var guide = host.landscape_night_hud.route_guide
	guide.text = hint if active and pixel else legend
	guide.modulate = NEXT_COLOR if active else Color.WHITE
	portrait_hint.visible = active and portrait
	if portrait_hint.visible:
		portrait_hint.text = hint
		portrait_hint.position = Vector2(0, 1470)
		portrait_hint.size = Vector2(host.mobile_night_panel.size.x, 30)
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
			var branch = "◇ 分岐\n" if on_path and node.get("next", []).size() > 1 else ""
			visual.label.text = branch + str(node.get("label", host._route_node_short_label(node)))
