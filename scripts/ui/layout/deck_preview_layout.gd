extends RefCounted

const MIN_ACTION_PX = 44.0
const CARD = Vector2(280, 374)

# Work from the original card dimensions each time to avoid accumulating
# offsets or zoom when the same preview survives rotation.
static func place(host, fit) -> void:
	var overlay = host.deck_preview_overlay
	if not overlay.is_visible_in_tree() or overlay.size.y <= 0:
		return
	var area = overlay.size
	var center = area * 0.5
	var pixels = maxf(0.01, float(host.get_window().size.y) / area.y)
	var touch_height = ceilf(MIN_ACTION_PX / pixels)
	var portrait = area.y > area.x
	var zoom = clampf(area.y / 720.0, 1.0, 1.9)
	var card = Vector2(-140, -187)
	var close_bottom = -197.0
	var confirm_top = 200.0
	var action_x = -140.0
	var with_fit = fit != null and fit.visible

	if host.deck_preview_upgrade_card.visible:
		# Switch to a column only when the two cards will be larger that way.
		var vertical_zoom = minf(area.y / 1070.0, (area.y - 2 * touch_height) / 952.0)
		var stack = vertical_zoom > zoom + 0.18
		if stack:
			zoom = minf(vertical_zoom, 3.0)
			card = Vector2(-140, -399)
			close_bottom = -455.0
			confirm_top = 456.0
		else:
			card.x = -304
			close_bottom = -244.0 if touch_height / zoom > 64 else -272.0
		var after = Vector2(-140, 69) if stack else Vector2(24, -187)
		place_card(host, host.deck_preview_upgrade_card, host.deck_preview_upgrade_visual, center + after * zoom, zoom)
		_heading(host, host.deck_preview_before_label, center + (card - Vector2(0, 45)) * zoom, zoom)
		_heading(host, host.deck_preview_after_label, center + (after - Vector2(0, 45)) * zoom, zoom)
		var arrow = host.deck_preview_upgrade_arrow
		arrow.text = "▼" if stack else "▶"
		_font(host, arrow, 24 * zoom)
		arrow.size = Vector2(44, 48) * zoom
		arrow.position = center - arrow.size * 0.5
	elif with_fit:
		if portrait:
			zoom = minf(3.0, minf(area.y / 856.0, (area.y - 2 * touch_height) / 754.0))
			card.y = -335
			close_bottom = -345.0
			confirm_top = 52.0
		else:
			zoom = minf(zoom, area.x / 790.0)
			card.x = -372
			action_x = card.x
	elif portrait:
		zoom = minf(3.0, area.y / 560.0)

	place_card(host, host.deck_preview_card, host.deck_preview_visual, center + card * zoom, zoom)
	var close = host.deck_preview_close_button
	_button(host, close, zoom, maxf(48 * zoom, touch_height))
	close.position = center + Vector2(action_x, close_bottom) * zoom - Vector2(0, close.size.y)
	for confirm in [host.deck_preview_delete_button, host.deck_preview_reward_button]:
		_button(host, confirm, zoom, maxf(52 * zoom, touch_height))
		confirm.position = center + Vector2(action_x, confirm_top) * zoom
	if with_fit:
		var fit_top = host.deck_preview_reward_button.get_rect().end.y + 14 * zoom
		# Leave space for a three-line power hint at 130% text size.
		var fit_zoom = minf(zoom * 0.85, (area.y - fit_top - 24) / 480.0) if portrait else zoom
		var width = minf(area.x * 0.86, 530 * fit_zoom) if portrait else 440 * zoom
		for label in fit.label_sizes:
			_font(host, label, fit.label_sizes[label] * fit_zoom)
		fit.size = Vector2(width, 374 * fit_zoom)
		fit.position = Vector2(center.x - fit.size.x * 0.5, fit_top) if portrait else center + Vector2(-68, -187) * zoom

# Resize the controls and fonts at native resolution. A scaled transform
# magnifies glyphs rasterized for a much smaller phone viewport.
static func place_card(host, panel: Button, visual: Dictionary, origin: Vector2, zoom: float) -> void:
	panel.size = CARD * zoom
	panel.position = origin
	fit_card_labels(host, visual, zoom)

static func fit_card_labels(host, visual: Dictionary, zoom: float) -> void:
	_font(host, visual.cost, 25 * zoom)
	_fit_line(host, visual.name, 22 * zoom, CARD.x * zoom * 0.69)
	# The rules panel spans 88% of the face with eight pixels of padding on
	# each side. Long target names should not leave a single character below.
	_fit_line(host, visual.type, 17 * zoom, CARD.x * zoom * 0.88 - 18)
	for label in [visual.name, visual.cost]:
		label.add_theme_constant_override("outline_size", ceili(3 * zoom))
		label.add_theme_color_override("font_outline_color", Color("0b121f"))
	_font(host, visual.effect, 18 * zoom, "normal_font_size")
	_font(host, visual.preview_cost, 16 * zoom)

static func _fit_line(host, label: Label, points: float, limit: float) -> void:
	var base = maxi(1, roundi(points))
	var font = label.get_theme_font("font")
	_font(host, label, base)
	# Measure the final raster size. Rounding at 130% can wrap a trailing +.
	while base > 1:
		var width = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
		if width <= limit:
			break
		base = clampi(floori(base * limit / width), 1, base - 1)
		_font(host, label, base)

static func _heading(host, label: Label, origin: Vector2, zoom: float) -> void:
	_font(host, label, 20 * zoom)
	label.size = Vector2(280, 36) * zoom
	label.position = origin

static func _button(host, button: Button, zoom: float, height: float) -> void:
	_font(host, button, 16 * zoom)
	button.size = Vector2(280 * zoom, height)

static func _font(host, node: Control, points: float, key: String = "font_size") -> void:
	node.set_meta(host.ACCESSIBILITY_FONT_SIZE_KEYS[key], roundi(points))
	host._apply_accessibility_to_node(node, float(host.settings.get("text_scale", 1.0)))
