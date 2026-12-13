extends RefCounted

const ResponsiveLayout = preload("res://scripts/ui/layout/responsive_layout.gd")

# One set of measurements per render. Button hit boxes, icons and line
# endpoints use the same geometry even while a resize is being processed.
var compact: bool
var units: float
var node_size: Vector2
var area: Rect2
var side_by_side: bool

func arrange(host, max_depth: int) -> void:
	compact = ResponsiveLayout.small_landscape(host)
	units = host.get_viewport_rect().size.x / maxf(320, host.get_window().size.x)
	var panel = host.mobile_night_panel
	var hud = host.landscape_night_hud.panel
	hud.position = Vector2(8, 8)
	var width = maxf(host.get_viewport_rect().size.x - 16.0, panel.size.x)
	hud.size = Vector2(width - 16, hud.get_combined_minimum_size().y if compact else 108)
	var scroll = host.mobile_night_scroll
	var canvas = host.mobile_night_canvas
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var viewport_width = maxf(960.0, scroll.size.x)
	var height = maxf(560.0, panel.size.y)
	var canvas_width = maxf(viewport_width * 1.55, 240.0 + max_depth * 170.0)
	node_size = Vector2(132, 116)
	area = Rect2(84, 124, canvas_width - 168, height - 154)
	if compact:
		# Up to three lanes in a column. On the shortest screens place
		# the picture beside the name so each target still fits a finger.
		var top = hud.position.y + hud.size.y
		var bottom = height - scroll.get_h_scroll_bar().get_combined_minimum_size().y - 3 * units
		var usable = maxf(3 * ceilf(44 * units), bottom - top)
		var row = usable / 3.0
		var scale = float(host.settings.text_scale)
		side_by_side = row < (51 + 19 * scale) * units
		var target_width = (96 * scale + (30 if side_by_side else 0)) * units
		node_size = Vector2(ceilf(target_width), maxf(ceilf(44 * units), floorf(minf(row - 4 * units, 80 * units))))
		var inset = 16 * units
		var pitch = node_size.x + 38 * units
		canvas_width = maxf(viewport_width, 2 * inset + node_size.x + max_depth * pitch)
		area = Rect2(inset, top, canvas_width - 2 * inset, usable)
	canvas.custom_minimum_size = Vector2(canvas_width, height)
	canvas.size = canvas.custom_minimum_size

func position(depth: int, max_depth: int, lane: int, count: int) -> Vector2:
	var x = lerpf(area.position.x, area.end.x - node_size.x, float(depth) / maxi(1, max_depth))
	var center = (lane + 0.5) / maxf(1, count)
	if not compact:
		var centers = [0.5]
		match count:
			2: centers = [0.34, 0.66]
			3: centers = [0.22, 0.5, 0.78]
			4: centers = [0.14, 0.38, 0.62, 0.86]
		center = centers[clampi(lane, 0, centers.size() - 1)]
	return Vector2(x, area.position.y + area.size.y * center - node_size.y * 0.5)

func fit_compact_node(host, visual: Dictionary) -> void:
	var icon = roundf((31 if side_by_side else 42) * units)
	var left = 4 * units if side_by_side else (node_size.x - icon) * 0.5
	var top = (node_size.y - icon) * 0.5 if side_by_side else 2 * units
	visual.root.offset_left = left - node_size.x * 0.5
	visual.root.offset_right = visual.root.offset_left + icon
	visual.root.offset_top = top
	visual.root.offset_bottom = top + icon
	var label = visual.label
	label.offset_left = left + icon if side_by_side else 3 * units
	label.offset_right = -3 * units
	label.offset_top = 0.0 if side_by_side else top + icon
	label.offset_bottom = 0.0
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host._set_ui_font(label, 12.5 * units)
