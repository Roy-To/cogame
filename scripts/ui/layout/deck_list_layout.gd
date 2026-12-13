extends RefCounted

const ResponsiveLayout = preload("res://scripts/ui/layout/responsive_layout.gd")
const DeckPreviewLayout = preload("res://scripts/ui/layout/deck_preview_layout.gd")
const CardWidgets = preload("res://scripts/ui/builders/card_widgets.gd")
const STACK = Vector2(180, 240)
const STEP = 205.0
const GAP = 18.0

var headings = []
var counts = []
var empty_label: Label

func reset() -> void:
	headings.clear()
	counts.clear()
	empty_label = null

func add_cost(host, cost: int, count: int) -> void:
	var label = Label.new()
	label.text = "%s COST  (%d枚)" % ["X" if cost < 0 else str(cost), count]
	label.add_theme_color_override("font_color", host.GOLD)
	host.deck_canvas.add_child(label)
	headings.append(label)
	counts.append(count)

# Reflow the existing buttons. A preview and its original choice index
# must survive a rotation, even in a filtered upgrade or removal list.
func apply(host, filters) -> void:
	var portrait = ResponsiveLayout.is_portrait_mock_view(host)
	var area = host.get_viewport_rect().size
	var pixels = maxf(0.01, host.get_window().size.x / area.x)
	var scroll = host.deck_canvas.get_parent()
	scroll.follow_focus = host.input_mode_manager.uses_focus_navigation()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if portrait else ScrollContainer.SCROLL_MODE_AUTO
	host.deck_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if portrait else TextServer.AUTOWRAP_OFF
	host.deck_close_button.custom_minimum_size = Vector2(ceilf(70 / pixels), ceilf(46 / pixels)) if portrait else Vector2(132, 56)
	_font(host, host.deck_summary_label, 16 / pixels if portrait else 24)
	_font(host, host.deck_close_button, 13 / pixels if portrait else 12)
	_font(host, host.deck_hint_label, 12 / pixels if portrait else 16)
	filters.fit_buttons(host, portrait, pixels)
	# Allow for the overlay's margins, panel padding and vertical scrollbar.
	var available = area.x - 72 - scroll.get_v_scroll_bar().get_combined_minimum_size().x
	if empty_label != null:
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_font(host, empty_label, 15 / pixels if portrait else 20)
		empty_label.position = Vector2(0, 54)
		empty_label.size = Vector2(available if portrait else 620.0, 60)
	if portrait:
		_portrait(host, available, pixels)
	else:
		_stacks(host)
	var focus = host.get_viewport().gui_get_focus_owner()
	if host.deck_preview_overlay.visible:
		focus = host.deck_controller.preview_origin
	if focus != null and focus in host.deck_card_buttons:
		_reveal.call_deferred(scroll, focus)

func _reveal(scroll: ScrollContainer, focus: Control) -> void:
	if is_instance_valid(focus) and focus.is_visible_in_tree():
		scroll.ensure_control_visible(focus)

func _portrait(host, available: float, pixels: float) -> void:
	var columns = clampi(floori(available * pixels / 160.0), 2, 4)
	var width = floorf((available - (columns - 1) * GAP) / columns)
	var zoom = width / DeckPreviewLayout.CARD.x
	var step = ceilf(DeckPreviewLayout.CARD.y * zoom) + GAP
	var y = 0.0
	var index = 0
	var previous = []
	for group in range(headings.size()):
		var label = headings[group]
		_font(host, label, 14 / pixels)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.position = Vector2(0, y)
		label.size = Vector2(available, ceilf(26 / pixels))
		y += label.size.y + GAP * 0.5
		for row_start in range(0, counts[group], columns):
			var row = []
			for column in range(mini(columns, counts[group] - row_start)):
				var button = host.deck_card_buttons[index]
				var visual = _face(host, index, true)
				button.custom_minimum_size = Vector2.ZERO
				DeckPreviewLayout.place_card(host, button, visual, Vector2(column * (width + GAP), y), zoom)
				button.focus_neighbor_bottom = NodePath()
				button.focus_neighbor_top = NodePath() if previous.is_empty() else button.get_path_to(previous[mini(column, previous.size() - 1)])
				row.append(button)
				index += 1
			for column in range(previous.size()):
				previous[column].focus_neighbor_bottom = previous[column].get_path_to(row[mini(column, row.size() - 1)])
			previous = row
			y += step
	host.deck_canvas.custom_minimum_size = Vector2(available, maxf(y, 300))

func _stacks(host) -> void:
	var height = 300.0
	var index = 0
	for column in range(headings.size()):
		var x = column * STEP
		var label = headings[column]
		_font(host, label, 18)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(x, 0)
		label.size = Vector2(STACK.x, 36)
		for pos in range(counts[column]):
			var button = host.deck_card_buttons[index]
			_face(host, index, false)
			button.custom_minimum_size = STACK
			button.size = STACK
			button.position = Vector2(x, 44 + pos * STACK.y * 0.5)
			# Overlapping cards are not geometric neighbors to Godot.
			button.focus_neighbor_top = button.get_path_to(host.deck_card_buttons[index - 1]) if pos > 0 else NodePath()
			button.focus_neighbor_bottom = button.get_path_to(host.deck_card_buttons[index + 1]) if pos + 1 < counts[column] else NodePath()
			height = maxf(height, button.get_rect().end.y)
			index += 1
	host.deck_canvas.custom_minimum_size = Vector2(maxf(620, headings.size() * STEP - 25), height + 12)

func _face(host, index: int, portrait: bool) -> Dictionary:
	var visual = host.deck_card_visuals[index]
	if not visual.is_empty() and visual.has("preview_cost") == portrait:
		return visual
	var button = host.deck_card_buttons[index]
	if not visual.is_empty():
		button.remove_child(visual.aspect)
		visual.aspect.queue_free()
	visual = CardWidgets.attach_preview_visual(button) if portrait else CardWidgets.attach_card_visual(button, false)
	host._render_card_visual(visual, button.get_meta("deck_card"), false)
	host.deck_card_visuals[index] = visual
	return visual

func _font(host, node: Control, points: float) -> void:
	node.set_meta(host.ACCESSIBILITY_FONT_SIZE_KEYS.font_size, roundi(points))
	host._apply_accessibility_to_node(node, float(host.settings.get("text_scale", 1.0)))
	# Rotating can shrink a cost heading. A cached portrait minimum would
	# push the label into the first card of its landscape stack.
	node.update_minimum_size()
