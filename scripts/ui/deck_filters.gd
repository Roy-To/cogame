extends HFlowContainer

signal changed

var types = {}
var costs = {}
var reset_button: Button
var selected_type = null
var selected_cost = null

# Build from the complete, sorted list. Counts stay stable while narrowing the
# results, and even the order of filter buttons reveals nothing about draws.
func setup(host, cards: Array, type_order: Callable) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	types.clear()
	costs.clear()
	selected_type = null
	selected_cost = null
	visible = not cards.is_empty()
	if not visible:
		return
	var type_counts = {}
	var cost_counts = {}
	for card in cards:
		var kind = str(card.get("type", "skill"))
		var cost = int(card.get("cost", -1))
		type_counts[kind] = type_counts.get(kind, 0) + 1
		cost_counts[cost] = cost_counts.get(cost, 0) + 1
	var kinds = type_counts.keys()
	kinds.sort_custom(func(a, b): return type_order.call(a) < type_order.call(b))
	var type_row = HBoxContainer.new()
	var cost_row = HBoxContainer.new()
	add_child(type_row)
	add_child(cost_row)
	for kind in kinds:
		types[kind] = _button(host, type_row, "%s  %d枚" % [host._card_type_label(kind), type_counts[kind]], "day")
		types[kind].pressed.connect(_select.bind(kind, true))
	for cost in cost_counts:
		costs[cost] = _button(host, cost_row, "%s EN  %d枚" % ["X" if cost < 0 else str(cost), cost_counts[cost]], "rest")
		costs[cost].pressed.connect(_select.bind(cost, false))
	reset_button = _button(host, self, "絞り込み解除", "neutral")
	reset_button.toggle_mode = false
	reset_button.disabled = true
	reset_button.pressed.connect(_reset)

func fit_buttons(host, portrait: bool, pixels: float) -> void:
	if types.is_empty():
		return
	# One row per filter dimension on phones. Keep the count below the
	# caption so that the five types and X-cost cards can all be reached.
	var flags = SIZE_EXPAND_FILL if portrait else SIZE_FILL
	var type_row = get_child(0)
	type_row.custom_minimum_size.x = maxf(0, get_viewport_rect().size.x - 76) if portrait else 0
	type_row.size_flags_horizontal = flags
	get_child(1).size_flags_horizontal = flags
	for button in types.values() + costs.values() + [reset_button]:
		button.size_flags_horizontal = flags if button != reset_button else SIZE_FILL
		button.custom_minimum_size = Vector2(ceilf(44 / pixels), ceilf(44 / pixels)) if portrait else Vector2(0, 44)
		var caption = button.get_meta("caption")
		if button == reset_button:
			button.text = "解除" if portrait else caption
		else:
			button.text = caption.replace("  ", "\n") if portrait else caption
		button.set_meta(host.ACCESSIBILITY_FONT_SIZE_KEYS.font_size, roundi(12 / pixels) if portrait else 20)
	host._apply_accessibility_to_node(self, float(host.settings.get("text_scale", 1.0)))

func _button(host, row: Container, caption: String, tone: String) -> Button:
	var button = Button.new()
	host.card_touch.watch(button)
	host._style_button(button, tone)
	button.text = caption
	button.set_meta("caption", caption)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.toggle_mode = true
	button.add_theme_font_size_override("font_size", 20)
	var active = button.get_theme_stylebox("pressed").duplicate()
	active.bg_color = Color("604524")
	active.border_color = host.GOLD
	active.set_border_width_all(3)
	button.add_theme_stylebox_override("pressed", active)
	button.add_theme_stylebox_override("hover_pressed", active)
	row.add_child(button)
	return button

func _select(key, by_type: bool) -> void:
	if by_type:
		selected_type = null if selected_type == key else key
	else:
		selected_cost = null if selected_cost == key else key
	_refresh()

func _reset() -> void:
	selected_type = null
	selected_cost = null
	_refresh()

func _refresh() -> void:
	for kind in types:
		types[kind].set_pressed_no_signal(selected_type == kind)
	for cost in costs:
		costs[cost].set_pressed_no_signal(selected_cost == cost)
	reset_button.disabled = selected_type == null and selected_cost == null
	changed.emit()

func matches(card: Dictionary) -> bool:
	return (selected_type == null or str(card.get("type", "skill")) == selected_type) \
		and (selected_cost == null or int(card.get("cost", -1)) == selected_cost)
