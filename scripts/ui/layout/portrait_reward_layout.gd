extends Control

const CardWidgets = preload("res://scripts/ui/builders/card_widgets.gd")
const DeckPreviewLayout = preload("res://scripts/ui/layout/deck_preview_layout.gd")

# The outer grid gives this row the height left after the header, the input
# hint and the skip button. Refit when those change as well as on rotation.
const GAP = 16.0
const RATIO = DeckPreviewLayout.CARD.x / DeckPreviewLayout.CARD.y

var columns = 1
var host
var original_fonts = {}
var option_icons = []
var faces = {}

func _init() -> void:
	hide()
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	resized.connect(_layout)

# Reuse the comparison face, including its high-contrast rules panel.
# The same buttons must keep their ordinary faces for the next shop or hand.
func card_face(button: Button, index: int) -> Dictionary:
	if not faces.has(index):
		faces[index] = CardWidgets.attach_preview_visual(button)
		CardWidgets.set_card_visual_rect(faces[index].shop_price, 0.46, 0.17, 0.94, 0.31)
	faces[index].aspect.show()
	return faces[index]

func fit_choices(game) -> void:
	host = game
	host.action_grid.size_flags_vertical = SIZE_EXPAND_FILL
	var pixels = maxf(0.01, float(host.get_window().size.x) / host.get_viewport_rect().size.x)
	_font(host.action_header_label, 19 / pixels)
	_font(host.action_hint_label, 12 / pixels)
	var skip = host.action_card_reward_layout.footer_row.get_child(0)
	# The bottom row can be one or two cards wide after the header reflows.
	if get_child_count() > 0:
		skip.focus_neighbor_top = skip.get_path_to(get_child(-1))
	skip.custom_minimum_size = Vector2(0, ceilf(48 / pixels))
	_font(skip, 15 / pixels)
	_layout()

func fit_options(game) -> void:
	host = game
	var pixels = maxf(0.01, float(host.get_window().size.x) / host.get_viewport_rect().size.x)
	_font(host.action_hint_label, 13 / pixels)
	for i in host.current_actions.size():
		var row = host.action_icon_label_visuals[i]
		var button = host.action_buttons[i]
		if not row.root.visible:
			_fit_shop_slot(button, i, pixels)
			continue
		_font(row.title, 16 / pixels)
		_font(row.detail, 14 / pixels)
		_font(row.badge, 11 / pixels)
		option_icons.append(row.image)
		row.image.custom_minimum_size = Vector2.ONE * roundf(32 / pixels)
		# The button is not a container. Its wrapped child can change height
		# again when the page scrollbar appears or the text scale changes.
		var update = _fit_row.bind(button, row.root)
		if not row.root.minimum_size_changed.is_connected(update):
			row.root.minimum_size_changed.connect(update)
		_fit_row(button, row.root)

func _fit_shop_slot(button: Button, index: int, pixels: float) -> void:
	if button.get_parent() == host.action_card_reward_layout.footer_row:
		_font(button, 15 / pixels)
		button.custom_minimum_size = Vector2(0, ceilf(58 / pixels))
		return
	# The two-column shelf manages the button positions. Leave room for
	# the frame, scrollbar and column gap when sizing the card faces.
	var width = floorf(host.get_viewport_rect().size.x * 0.5) - 48
	button.custom_minimum_size = Vector2(0, ceilf(width / RATIO))
	if not faces.has(index) or not faces[index].aspect.visible:
		_font(button, 14 / pixels)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	var visual = faces[index]
	DeckPreviewLayout.fit_card_labels(host, visual, width / DeckPreviewLayout.CARD.x)
	_font(visual.shop_price, 13 / pixels)

func _fit_row(button: Button, margin: MarginContainer) -> void:
	if host == null or option_icons.is_empty() or not margin.visible:
		return
	var units = host.get_viewport_rect().size.x / maxf(1, host.get_window().size.x)
	button.custom_minimum_size.y = ceilf(maxf(66 * units, margin.get_combined_minimum_size().y + 12 * units))

func restore() -> void:
	hide()
	if host == null:
		return
	var footer = host.action_card_reward_layout.footer_row
	if footer.get_child_count() > 0:
		footer.get_child(0).focus_neighbor_top = NodePath()
	host.action_grid.size_flags_vertical = SIZE_FILL
	for visual in faces.values():
		visual.aspect.hide()
	for icon in option_icons:
		icon.custom_minimum_size = Vector2(64, 64)
	option_icons.clear()
	for node in original_fonts:
		_font(node, original_fonts[node])
	original_fonts.clear()
	host = null

func _layout() -> void:
	var count = get_child_count()
	if host == null or count == 0 or size.x < 1 or size.y < 1:
		return
	var width = 0.0
	for across in range(1, count + 1):
		var rows = ceili(float(count) / across)
		var fit = minf((size.x - GAP * (across - 1)) / across, (size.y - GAP * (rows - 1)) / rows * RATIO)
		if fit > width:
			columns = across
			width = fit
	var face = DeckPreviewLayout.CARD * (width / DeckPreviewLayout.CARD.x)
	var row_count = ceili(float(count) / columns)
	var top = (size.y - row_count * face.y - (row_count - 1) * GAP) * 0.5
	for i in range(count):
		var row = floori(float(i) / columns)
		var items = mini(columns, count - row * columns)
		var left = (size.x - items * face.x - (items - 1) * GAP) * 0.5
		var button = get_child(i)
		button.custom_minimum_size = Vector2.ZERO
		var origin = Vector2(left + (i % columns) * (face.x + GAP), top + row * (face.y + GAP)).round()
		DeckPreviewLayout.place_card(host, button, faces[i], origin, width / DeckPreviewLayout.CARD.x)

func _font(node: Control, points: float) -> void:
	var meta = host.ACCESSIBILITY_FONT_SIZE_KEYS.font_size
	if not original_fonts.has(node):
		original_fonts[node] = node.get_meta(meta, node.get_theme_font_size("font_size"))
	node.set_meta(meta, maxi(1, roundi(points)))
	host._apply_accessibility_to_node(node, float(host.settings.get("text_scale", 1.0)))
