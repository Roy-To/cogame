extends RefCounted

const UiStyles = preload("res://scripts/ui/builders/ui_styles.gd")

static func build_landscape_pixel_hud(host, parent: Control, show_route_guide: bool = false) -> Dictionary:
	var panel = PanelContainer.new()
	panel.visible = false
	panel.z_index = 120
	UiStyles.apply_panel_style(host, panel, Color("0a1320", 0.96), Color("5c8295"), 0)
	parent.add_child(panel)
	var header_box = VBoxContainer.new()
	header_box.add_theme_constant_override("separation", 4)
	panel.add_child(header_box)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	header_box.add_child(row)
	var title_label = Label.new()
	title_label.custom_minimum_size = Vector2(205, 0)
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 20)
	title_label.add_theme_color_override("font_color", host.TEXT_MAIN)
	row.add_child(title_label)
	var resource_row = HBoxContainer.new()
	resource_row.add_theme_constant_override("separation", 12)
	resource_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(resource_row)
	var resource_values = {
		"hp": make_landscape_battle_resource(host, resource_row, host.RESOURCE_ICON_HP, Color("de6b5b"), host._resource_tooltip_text("hp"), 28, 20),
		"mp": make_landscape_battle_resource(host, resource_row, host.RESOURCE_ICON_MP, Color("75d9c8"), host._resource_tooltip_text("mp"), 28, 20),
		"backflow": make_landscape_battle_resource(host, resource_row, host.RESOURCE_ICON_BACKFLOW, Color("c68ab8"), host._resource_tooltip_text("backflow"), 28, 20),
		"count": make_landscape_battle_resource(host, resource_row, host.RESOURCE_ICON_ENERGY, Color("b8b3a5"), host._resource_tooltip_text("backflow_count"), 28, 20),
	}
	var resource_label = Label.new()
	resource_label.visible = false
	resource_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resource_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	resource_label.add_theme_font_size_override("font_size", 18)
	resource_label.add_theme_color_override("font_color", host.TEXT_MAIN)
	row.add_child(resource_label)
	var distortion_icon = make_landscape_distortion_icon(row, 34)
	var meta_label = Label.new()
	meta_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	meta_label.add_theme_font_size_override("font_size", 14)
	meta_label.add_theme_color_override("font_color", host.TEXT_MUTE)
	row.add_child(meta_label)
	var deck_button = Button.new()
	deck_button.text = "デッキ"
	deck_button.tooltip_text = "現在保有しているカードを見る"
	deck_button.custom_minimum_size = Vector2(64, 34)
	deck_button.pressed.connect(host._on_deck_button_pressed)
	UiStyles.style_button(host, deck_button, "memory")
	deck_button.add_theme_font_size_override("font_size", 14)
	row.add_child(deck_button)
	var config_button = Button.new()
	config_button.text = "⚙"
	config_button.tooltip_text = "設定"
	config_button.custom_minimum_size = Vector2(46, 34)
	config_button.pressed.connect(host._show_config_panel)
	UiStyles.style_button(host, config_button, "neutral")
	config_button.add_theme_font_size_override("font_size", 20)
	row.add_child(config_button)
	var title_button = Button.new()
	title_button.text = "↩"
	title_button.tooltip_text = "タイトルへ"
	title_button.custom_minimum_size = Vector2(42, 34)
	title_button.pressed.connect(host._show_title_overlay)
	UiStyles.style_button(host, title_button, "neutral")
	title_button.add_theme_font_size_override("font_size", 18)
	row.add_child(title_button)
	var controls = [deck_button, config_button, title_button]
	for button in controls:
		host.card_touch.watch(button)
	var lower: BoxContainer = header_box
	if show_route_guide:
		lower = BoxContainer.new()
		lower.vertical = true
		lower.add_theme_constant_override("separation", 4)
		header_box.add_child(lower)
	var route_guide = Label.new()
	route_guide.visible = show_route_guide
	route_guide.text = "◆ 現在地　▶ 移動可能　✓ 通過済み　— 未到達"
	route_guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	route_guide.add_theme_font_size_override("font_size", 13)
	route_guide.add_theme_color_override("font_color", host.TEXT_MUTE)
	lower.add_child(route_guide)
	var relic_flow = make_landscape_relic_strip(host, lower, 0, 48)
	return {
		"panel": panel,
		"controls": controls,
		"resource_row": resource_row,
		"title": title_label,
		"resources": resource_label,
		"resource_values": resource_values,
		"distortion_icon": distortion_icon,
		"relic_flow": relic_flow,
		"meta": meta_label,
		"route_guide": route_guide,
	}

# Compact headers use text labels so the player need not recognise the icons.
# Every change has a desktop counterpart for rotation and window resizing.
static func fit(host, hud: Dictionary, short: bool) -> int:
	var unit = host.get_viewport_rect().size.x / maxf(320, host.get_window().size.x)
	var narrow = host.get_window().size.x < 760
	var value_size = 12 if narrow else 13
	var values = hud.resource_values
	hud.meta.visible = not short
	hud.title.custom_minimum_size.x = ceilf(52 * unit * float(host.settings.text_scale)) if short else 205
	hud.title.visible = not (short and narrow)
	if short:
		hud.title.text = "Day %d" % host.state.day
	host._set_ui_font(hud.title, 14 * unit if short else 20)
	hud.resource_row.add_theme_constant_override("separation", ceili(9 * unit) if short else 12)
	for key in values:
		var value = values[key]
		var group = value.get_parent()
		group.visible = not short or key != "count"
		group.get_child(0).visible = not short
		host._set_ui_font(value, value_size * unit if short else 20)
	if short:
		values.hp.text = "HP " + values.hp.text
		values.mp.text = "MP " + values.mp.text
		values.backflow.text = "逆流 " + values.backflow.text + "\n累計 " + str(host.state.backflow_total_count) + "回"
		hud.distortion_icon.custom_minimum_size = Vector2.ONE * ceilf(23 * unit)
	else:
		hud.distortion_icon.custom_minimum_size = Vector2(34, 34)
	var captions = ["デッキ", "設定", "タイトル"] if short else ["デッキ", "⚙", "↩"]
	var sizes = [Vector2(64, 34), Vector2(46, 34), Vector2(42, 34)]
	var points = [14, 20, 18]
	for i in hud.controls.size():
		var button = hud.controls[i]
		button.text = captions[i]
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER if short else HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2.ONE * ceilf(44 * unit) if short else sizes[i]
		host._set_ui_font(button, 12.5 * unit if short else points[i])
	var icon_size = ceili(44 * unit) if short else 48
	var scroll = hud.relic_flow.get_parent()
	var strip = scroll.get_parent()
	strip.visible = not short or not host.state.relics.is_empty()
	if hud.route_guide.visible:
		# A second row holds both the hint and any relics. Keep its width
		# stable while the player is holding a destination on a short map.
		var guide = hud.route_guide
		var lower = guide.get_parent()
		var upper = hud.resource_row.get_parent()
		lower.vertical = not short
		# At small browser heights put relics on the first line, leaving
		# the full width for the route hint and three rows for destinations.
		var inline_relics = short and host.get_window().size.y < 258
		var parent = upper if inline_relics else lower
		if strip.get_parent() != parent:
			strip.reparent(parent, false)
			if inline_relics:
				parent.move_child(strip, hud.distortion_icon.get_index())
		hud.resource_row.size_flags_horizontal = Control.SIZE_FILL if inline_relics and strip.visible else Control.SIZE_EXPAND_FILL
		strip.get_child(0).visible = not inline_relics
		guide.size_flags_horizontal = Control.SIZE_EXPAND_FILL if short else Control.SIZE_FILL
		guide.size_flags_stretch_ratio = 2.45 if short else 1.0
		guide.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		guide.clip_text = short
		host._set_ui_font(guide, 12.5 * unit if short else 13)
	scroll.custom_minimum_size.y = icon_size + 2
	var heading = strip.get_child(0)
	heading.text = "レリック" if short else "RELIC"
	host._set_ui_font(heading, 12 * unit if short else 12)
	return icon_size

static func make_landscape_distortion_icon(parent: Node, icon_size: int) -> TextureRect:
	var icon = TextureRect.new()
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	icon.mouse_default_cursor_shape = Control.CURSOR_HELP
	icon.tooltip_text = "歪み：安定"
	parent.add_child(icon)
	return icon

static func make_landscape_relic_strip(host, parent: Node, strip_width: int, button_size: int) -> HBoxContainer:
	var section = HBoxContainer.new()
	section.add_theme_constant_override("separation", 4)
	section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(section)
	var heading = Label.new()
	heading.text = "RELIC"
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 12)
	heading.add_theme_color_override("font_color", host.GOLD)
	section.add_child(heading)
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(strip_width, button_size + 2)
	if strip_width <= 0:
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	section.add_child(scroll)
	var flow = HBoxContainer.new()
	flow.add_theme_constant_override("separation", 4)
	scroll.add_child(flow)
	return flow

static func make_landscape_battle_resource(host, parent: HBoxContainer, icon_path: String, tint: Color, tooltip: String, icon_size: int = 34, font_size: int = 24) -> Label:
	var item = HBoxContainer.new()
	item.add_theme_constant_override("separation", 6)
	item.tooltip_text = tooltip
	item.mouse_default_cursor_shape = Control.CURSOR_HELP
	parent.add_child(item)
	var icon = TextureRect.new()
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.texture = host._load_image_texture(icon_path)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.modulate = tint
	icon.tooltip_text = tooltip
	icon.mouse_default_cursor_shape = Control.CURSOR_HELP
	item.add_child(icon)
	var value = Label.new()
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.add_theme_font_size_override("font_size", font_size)
	value.add_theme_color_override("font_color", Color("e8e3d8"))
	value.tooltip_text = tooltip
	value.mouse_default_cursor_shape = Control.CURSOR_HELP
	item.add_child(value)
	return value
