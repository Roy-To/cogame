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
	var route_guide = Label.new()
	route_guide.visible = show_route_guide
	route_guide.text = "◆ 現在地　▶ 移動可能　✓ 通過済み　— 未到達"
	route_guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	route_guide.add_theme_font_size_override("font_size", 13)
	route_guide.add_theme_color_override("font_color", host.TEXT_MUTE)
	header_box.add_child(route_guide)
	var relic_flow = make_landscape_relic_strip(host, header_box, 0, 48)
	return {
		"panel": panel,
		"title": title_label,
		"resources": resource_label,
		"resource_values": resource_values,
		"distortion_icon": distortion_icon,
		"relic_flow": relic_flow,
		"meta": meta_label,
		"route_guide": route_guide,
	}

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
