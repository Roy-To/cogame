extends RefCounted

static func style_day_action_icon_button(host, button: Button, disabled_state: bool, used_state: bool, environment_hotspot: bool = false) -> void:
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color(0, 0, 0, 0)
	normal.border_color = Color(0, 0, 0, 0)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(0 if host._pixel_art_prototype_enabled() else 14)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	button.add_theme_stylebox_override("normal", normal)
	var hover = normal.duplicate()
	hover.bg_color = Color(0, 0, 0, 0) if disabled_state or used_state else Color("102d38", 0.25) if environment_hotspot else Color("f4f1ea", 0.08)
	hover.border_color = Color(0, 0, 0, 0) if disabled_state or used_state or not environment_hotspot else Color("6ccbd2", 0.72)
	button.add_theme_stylebox_override("hover", hover)
	var pressed = normal.duplicate()
	pressed.bg_color = Color(0, 0, 0, 0) if disabled_state or used_state else Color("16414b", 0.36) if environment_hotspot else Color("f4f1ea", 0.13)
	pressed.border_color = Color(0, 0, 0, 0) if disabled_state or used_state or not environment_hotspot else Color("85e1e5", 0.86)
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled = normal.duplicate()
	disabled.bg_color = Color(0, 0, 0, 0)
	disabled.border_color = Color(0, 0, 0, 0)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", Color(0, 0, 0, 0) if environment_hotspot else host.TEXT_MAIN)
	button.add_theme_color_override("font_hover_color", host.TEXT_MAIN)
	button.add_theme_color_override("font_pressed_color", host.TEXT_MAIN)
	button.add_theme_color_override("font_disabled_color", Color(0, 0, 0, 0) if environment_hotspot else host.TEXT_MUTE)
	button.add_theme_constant_override("outline_size", 0)
	button.add_theme_font_size_override("font_size", 18 if environment_hotspot else 20)

static func style_battle_enemy_button(host, button: Button, selected: bool, disabled_state: bool) -> void:
	var landscape_sprite = host._use_landscape_pixel_battle()
	var fill = Color(0.02, 0.04, 0.06, 0.08) if landscape_sprite else (Color("101b29", 0.94) if not disabled_state else Color("171a20", 0.76))
	var edge = Color(0, 0, 0, 0) if landscape_sprite else (host.GOLD if selected else (Color("665d69") if disabled_state else host.RED.darkened(0.08)))
	var normal = StyleBoxFlat.new()
	normal.bg_color = fill
	normal.border_color = edge
	normal.set_border_width_all(0 if landscape_sprite else 2 if selected else 1)
	normal.set_corner_radius_all(0 if host._pixel_art_prototype_enabled() else 14)
	normal.content_margin_left = 5
	normal.content_margin_right = 5
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5
	button.add_theme_stylebox_override("normal", normal)
	var hover = normal.duplicate()
	hover.bg_color = fill.lightened(0.08)
	button.add_theme_stylebox_override("hover", hover)
	var pressed = normal.duplicate()
	pressed.bg_color = fill.darkened(0.1)
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled = normal.duplicate()
	disabled.bg_color = fill.darkened(0.2)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", host.TEXT_MAIN)
	button.add_theme_color_override("font_disabled_color", host.TEXT_MUTE.darkened(0.25))

static func apply_panel_style(host, panel: PanelContainer, bg: Color, edge: Color, radius: int) -> void:
	var style = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(2 if host._pixel_art_prototype_enabled() else 1)
	style.set_corner_radius_all(0 if host._pixel_art_prototype_enabled() else radius)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)

static func apply_progress_style(host, bar: ProgressBar, fill_color: Color) -> void:
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color("233448")
	bg.set_corner_radius_all(0 if host._pixel_art_prototype_enabled() else 7)
	bg.content_margin_left = 0
	bg.content_margin_right = 0
	bg.content_margin_top = 0
	bg.content_margin_bottom = 0
	bar.add_theme_stylebox_override("background", bg)

	var fill = StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(0 if host._pixel_art_prototype_enabled() else 7)
	bar.add_theme_stylebox_override("fill", fill)

static func style_button(host, button: Button, tone: String) -> void:
	var palette = button_palette(host, tone)
	button.add_theme_color_override("font_color", palette["text"])
	button.add_theme_color_override("font_hover_color", palette["text"])
	button.add_theme_color_override("font_pressed_color", palette["text"])
	button.add_theme_color_override("font_disabled_color", palette["disabled_text"])
	button.add_theme_font_size_override("font_size", 12)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT

	var normal = StyleBoxFlat.new()
	normal.bg_color = palette["normal"]
	normal.border_color = palette["border"]
	normal.set_border_width_all(2 if host._pixel_art_prototype_enabled() else 1)
	normal.set_corner_radius_all(0 if host._pixel_art_prototype_enabled() else 18)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 12
	normal.content_margin_bottom = 12
	button.add_theme_stylebox_override("normal", normal)

	var hover = normal.duplicate()
	hover.bg_color = palette["hover"]
	button.add_theme_stylebox_override("hover", hover)

	var pressed = normal.duplicate()
	pressed.bg_color = palette["pressed"]
	button.add_theme_stylebox_override("pressed", pressed)

	var disabled = normal.duplicate()
	disabled.bg_color = palette["disabled"]
	disabled.border_color = palette["disabled_border"]
	button.add_theme_stylebox_override("disabled", disabled)

	var focus = hover.duplicate()
	focus.border_color = host.GOLD
	focus.set_border_width_all(3)
	focus.shadow_color = Color("09111d", 0.85)
	focus.shadow_size = 4
	button.add_theme_stylebox_override("focus", focus)

static func button_palette(host, tone: String) -> Dictionary:
	match tone:
		"day":
			return {
				"normal": Color("18314a"),
				"hover": Color("21415f"),
				"pressed": Color("142739"),
				"disabled": Color("0f1926"),
				"border": Color("69b9ff"),
				"disabled_border": Color("33485d"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
		"rest":
			return {
				"normal": Color("173241"),
				"hover": Color("21495c"),
				"pressed": Color("102734"),
				"disabled": Color("101a21"),
				"border": host.TEAL,
				"disabled_border": Color("38505b"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
		"shop":
			return {
				"normal": Color("372919"),
				"hover": Color("4a3620"),
				"pressed": Color("2a1f13"),
				"disabled": Color("1e1710"),
				"border": host.GOLD,
				"disabled_border": Color("5b4934"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
		"memory":
			return {
				"normal": Color("2d233a"),
				"hover": Color("3b2b4b"),
				"pressed": Color("221a2d"),
				"disabled": Color("18141d"),
				"border": Color("d39fff"),
				"disabled_border": Color("554766"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
		"danger":
			return {
				"normal": Color("3d1f22"),
				"hover": Color("50272b"),
				"pressed": Color("30171a"),
				"disabled": Color("201315"),
				"border": host.RED,
				"disabled_border": Color("614244"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
		"attack":
			return {
				"normal": Color("3b2024"),
				"hover": Color("4a272c"),
				"pressed": Color("30181b"),
				"disabled": Color("211316"),
				"border": Color("ef8d78"),
				"disabled_border": Color("624348"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
		"skill":
			return {
				"normal": Color("172f3b"),
				"hover": Color("1f3c4b"),
				"pressed": Color("122631"),
				"disabled": Color("101920"),
				"border": host.TEAL,
				"disabled_border": Color("35545e"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
		"power":
			return {
				"normal": Color("352943"),
				"hover": Color("463556"),
				"pressed": Color("291f35"),
				"disabled": Color("1d1723"),
				"border": Color("c99ae8"),
				"disabled_border": Color("574764"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
		"locked":
			return {
				"normal": Color("272a31"),
				"hover": Color("2c3139"),
				"pressed": Color("1d2025"),
				"disabled": Color("1a1b1f"),
				"border": Color("a6adb8"),
				"disabled_border": Color("5d6673"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
		"event":
			return {
				"normal": Color("213229"),
				"hover": Color("2a4135"),
				"pressed": Color("1a271f"),
				"disabled": Color("131a16"),
				"border": Color("97d6ab"),
				"disabled_border": Color("4f6456"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
		"slot_1":
			return {
				"normal": Color("18313b"),
				"hover": Color("20404c"),
				"pressed": Color("11242b"),
				"disabled": Color("10161a"),
				"border": host.SLOT_COLORS[0],
				"disabled_border": Color("41555d"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
		"slot_2":
			return {
				"normal": Color("382b17"),
				"hover": Color("473620"),
				"pressed": Color("2a2012"),
				"disabled": Color("19140f"),
				"border": host.SLOT_COLORS[1],
				"disabled_border": Color("61523e"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
		"slot_3":
			return {
				"normal": Color("3a241e"),
				"hover": Color("492d24"),
				"pressed": Color("2d1c18"),
				"disabled": Color("1b1412"),
				"border": host.SLOT_COLORS[2],
				"disabled_border": Color("634b46"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
		_:
			return {
				"normal": Color("162435"),
				"hover": Color("203246"),
				"pressed": Color("101b28"),
				"disabled": Color("10161e"),
				"border": host.PANEL_EDGE,
				"disabled_border": Color("374755"),
				"text": host.TEXT_MAIN,
				"disabled_text": host.TEXT_SOFT
			}
