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
var faces = []

func _init() -> void:
	hide()
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	resized.connect(_layout)

# Reuse the comparison face, including its high-contrast rules panel.
# The same buttons must keep their ordinary faces for the next shop or hand.
func card_face(button: Button, index: int) -> Dictionary:
	if index == faces.size():
		faces.append(CardWidgets.attach_preview_visual(button))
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

func restore() -> void:
	hide()
	if host == null:
		return
	host.action_card_reward_layout.footer_row.get_child(0).focus_neighbor_top = NodePath()
	host.action_grid.size_flags_vertical = SIZE_FILL
	for visual in faces:
		visual.aspect.hide()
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
