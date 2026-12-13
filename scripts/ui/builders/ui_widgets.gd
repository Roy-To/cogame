extends RefCounted

const CardWidgets = preload("res://scripts/ui/builders/card_widgets.gd")
const PortraitRewardLayout = preload("res://scripts/ui/layout/portrait_reward_layout.gd")
const UiStyles = preload("res://scripts/ui/builders/ui_styles.gd")

static func make_panel(host, parent: Node, title_text: String, accent: Color, min_height: float = 0.0) -> Dictionary:
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if min_height > 0.0:
		panel.custom_minimum_size = Vector2(0, min_height)
	UiStyles.apply_panel_style(host, panel, host.PANEL_BG, accent, 22)
	parent.add_child(panel)
	host.reveal_nodes.append(panel)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var title_row: HBoxContainer
	if title_text != "":
		title_row = HBoxContainer.new()
		box.add_child(title_row)

		var title = Label.new()
		title.text = title_text
		title.modulate = host.TEXT_MAIN
		title.add_theme_font_size_override("font_size", 18)
		title_row.add_child(title)

		var line = ColorRect.new()
		line.color = accent
		line.custom_minimum_size = Vector2(0, 2)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_row.add_child(line)

	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	return {"panel": panel, "body": body, "heading": title_row}

static func build_centerable_choice_row(parent: Control) -> Dictionary:
	var row = HBoxContainer.new()
	row.visible = false
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)

	var left_spacer = Control.new()
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_spacer.size_flags_stretch_ratio = 0.5
	row.add_child(left_spacer)

	var right_spacer = Control.new()
	right_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_spacer.size_flags_stretch_ratio = 0.5
	row.add_child(right_spacer)
	return {"row": row, "left_spacer": left_spacer, "right_spacer": right_spacer}

static func build_card_reward_layout(parent: Control) -> Dictionary:
	var portrait_grid = PortraitRewardLayout.new()
	parent.add_child(portrait_grid)
	var card_grid = GridContainer.new()
	card_grid.visible = false
	card_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_grid.add_theme_constant_override("h_separation", 10)
	card_grid.add_theme_constant_override("v_separation", 10)
	parent.add_child(card_grid)

	var footer_row = HBoxContainer.new()
	footer_row.visible = false
	footer_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(footer_row)
	return {"card_grid": card_grid, "portrait_grid": portrait_grid, "footer_row": footer_row}

static func build_event_choice_preview(host, parent: Control, mobile: bool) -> Dictionary:
	var panel = PanelContainer.new()
	panel.visible = false
	panel.z_index = 120
	panel.custom_minimum_size = Vector2(0, 0) if mobile else Vector2(330, 0)
	UiStyles.apply_panel_style(host, panel, Color("101d2c", 0.98), host.GOLD, 14)
	if mobile:
		parent.add_child(panel)
	else:
		host.add_child(panel)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	if mobile:
		panel.add_child(box)
	else:
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		panel.add_child(row)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(box)

	var effect_label = Label.new()
	effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect_label.add_theme_font_size_override("font_size", 18 if mobile else 16)
	effect_label.add_theme_color_override("font_color", host.TEXT_MAIN)
	box.add_child(effect_label)

	var hint = Label.new()
	hint.text = "内容を確認してから実行してください。" if mobile else "この選択肢を決定すると実行します。"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 15 if mobile else 13)
	hint.add_theme_color_override("font_color", host.GOLD)
	box.add_child(hint)

	var center = CenterContainer.new()
	center.visible = false
	var card_detail: Label
	if mobile:
		var card_row = HBoxContainer.new()
		card_row.alignment = BoxContainer.ALIGNMENT_CENTER
		card_row.add_theme_constant_override("separation", 24)
		box.add_child(card_row)
		card_row.add_child(center)
		card_detail = Label.new()
		card_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_detail.modulate = host.TEXT_MAIN
		card_detail.hide()
		card_row.add_child(card_detail)
	else:
		box.get_parent().add_child(center)

	var card_button = Button.new()
	card_button.custom_minimum_size = Vector2(260, 347)
	card_button.focus_mode = Control.FOCUS_NONE
	UiStyles.style_button(host, card_button, "memory")
	center.add_child(card_button)
	var visual = CardWidgets.attach_card_visual(card_button, true)
	var card_effect = visual.get("effect")
	if card_effect != null:
		card_effect.mouse_filter = Control.MOUSE_FILTER_STOP
		card_effect.scroll_active = true
		card_effect.gui_input.connect(host._on_event_preview_effect_gui_input.bind(card_effect))

	var result = {"panel": panel, "effect_label": effect_label, "card_center": center, "card": card_button, "visual": visual}
	if mobile:
		result["hint"] = hint
		result["card_detail"] = card_detail
		var controls = HBoxContainer.new()
		controls.add_theme_constant_override("separation", 10)
		box.add_child(controls)

		var back_button = Button.new()
		back_button.text = "◀ 選び直す"
		back_button.custom_minimum_size = Vector2(0, 58)
		back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		back_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		back_button.pressed.connect(host._on_mobile_event_choice_back_pressed)
		UiStyles.style_button(host, back_button, "neutral")
		controls.add_child(back_button)

		var execute_button = Button.new()
		execute_button.text = "▶ 決定して実行"
		execute_button.custom_minimum_size = Vector2(0, 58)
		execute_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		execute_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		execute_button.pressed.connect(host._on_mobile_event_choice_execute_pressed)
		UiStyles.style_button(host, execute_button, "shop")
		controls.add_child(execute_button)
		result["back_button"] = back_button
		result["execute_button"] = execute_button
	return result

static func build_icon_button_content(host, button: Button, icon_size: int, label_top: int, label_color: Color, backdrop_color: Color, icon_top: int = 5) -> Dictionary:
	button.text = ""
	button.icon = null
	var icon_backdrop = Panel.new()
	icon_backdrop.anchor_left = 0.5
	icon_backdrop.anchor_right = 0.5
	icon_backdrop.offset_left = -float(icon_size) * 0.5
	icon_backdrop.offset_top = icon_top
	icon_backdrop.offset_right = float(icon_size) * 0.5
	icon_backdrop.offset_bottom = icon_top + icon_size
	icon_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop_style = StyleBoxFlat.new()
	backdrop_style.bg_color = backdrop_color
	backdrop_style.set_corner_radius_all(0 if host._pixel_art_prototype_enabled() else 6)
	icon_backdrop.add_theme_stylebox_override("panel", backdrop_style)
	button.add_child(icon_backdrop)

	var icon = TextureRect.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 3
	icon.offset_top = 3
	icon.offset_right = -3
	icon.offset_bottom = -3
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_backdrop.add_child(icon)

	var label = Label.new()
	label.anchor_right = 1.0
	label.anchor_bottom = 1.0
	label.offset_left = 5
	label.offset_top = label_top
	label.offset_right = -5
	label.offset_bottom = -5
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", label_color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)
	return {"root": icon_backdrop, "icon": icon, "label": label}

static func make_metric_row(host, parent: Node, label_text: String, fill_color: Color, with_bar: bool, max_value: int) -> Dictionary:
	var row = VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)

	var head = HBoxContainer.new()
	row.add_child(head)

	var label = Label.new()
	label.text = label_text
	label.modulate = host.TEXT_MUTE
	label.add_theme_font_size_override("font_size", 12)
	head.add_child(label)

	var value = Label.new()
	value.text = "0"
	value.modulate = host.TEXT_MAIN
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", 14)
	head.add_child(value)

	var bar = null
	if with_bar:
		bar = ProgressBar.new()
		bar.max_value = max_value
		bar.show_percentage = false
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.custom_minimum_size = Vector2(0, 14)
		UiStyles.apply_progress_style(host, bar, fill_color)
		row.add_child(bar)
	return {"row": row, "label": label, "value": value, "bar": bar}

static func make_value_row(host, parent: Node, label_text: String, value_color: Color) -> Label:
	var row = HBoxContainer.new()
	parent.add_child(row)

	var label = Label.new()
	label.text = label_text
	label.modulate = host.TEXT_MUTE
	label.add_theme_font_size_override("font_size", 12)
	row.add_child(label)

	var value = Label.new()
	value.text = "0"
	value.modulate = value_color
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", 15)
	row.add_child(value)
	return value

static func make_rich(host, parent: Node, min_height: float) -> RichTextLabel:
	var rich = RichTextLabel.new()
	rich.fit_content = false
	rich.scroll_active = false
	rich.selection_enabled = true
	rich.custom_minimum_size = Vector2(0, min_height)
	rich.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rich.add_theme_color_override("default_color", host.TEXT_MAIN)
	rich.add_theme_font_size_override("normal_font_size", 14)
	parent.add_child(rich)
	return rich

static func make_chip(host, parent: Node, text_value: String, bg: Color, edge: Color) -> Dictionary:
	var panel = PanelContainer.new()
	UiStyles.apply_panel_style(host, panel, bg, edge, 18)
	parent.add_child(panel)

	var label = Label.new()
	label.text = text_value
	label.modulate = host.TEXT_MAIN
	label.add_theme_font_size_override("font_size", 12)
	panel.add_child(label)
	return {"panel": panel, "label": label}

static func make_header_resource_chip(host, parent: Node, metric_name: String, icon_path: String, edge: Color) -> Dictionary:
	var panel = PanelContainer.new()
	var metric_id = {"HP": "hp", "MP": "mp", "EN": "energy", "逆流": "backflow", "": "block"}.get(metric_name, "")
	var tooltip = host._resource_tooltip_text(metric_id)
	panel.tooltip_text = tooltip
	panel.mouse_default_cursor_shape = Control.CURSOR_HELP
	var style = StyleBoxFlat.new()
	style.bg_color = Color("101c2a", 0.9)
	style.border_color = edge.darkened(0.12)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 7
	style.content_margin_right = 9
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)

	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	panel.add_child(row)
	if icon_path != "":
		var icon = TextureRect.new()
		icon.custom_minimum_size = Vector2(26, 26)
		icon.texture = host._load_image_texture(icon_path)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.tooltip_text = tooltip
		icon.mouse_default_cursor_shape = Control.CURSOR_HELP
		row.add_child(icon)

	var name_label = Label.new()
	name_label.text = metric_name
	name_label.add_theme_font_size_override("font_size", 12)
	name_label.add_theme_color_override("font_color", host.TEXT_MUTE)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.tooltip_text = tooltip
	name_label.mouse_default_cursor_shape = Control.CURSOR_HELP
	row.add_child(name_label)

	var value = Label.new()
	value.text = "0"
	value.add_theme_font_size_override("font_size", 14)
	value.add_theme_color_override("font_color", host.TEXT_MAIN)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.tooltip_text = tooltip
	value.mouse_default_cursor_shape = Control.CURSOR_HELP
	row.add_child(value)
	return {"panel": panel, "label": name_label, "value": value}

static func make_distortion_badge(parent: Node) -> Dictionary:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(58, 58)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("1f2a36")
	style.border_color = Color("b9c8d3")
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)

	var icon = TextureRect.new()
	icon.custom_minimum_size = Vector2(48, 48)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(icon)
	return {"panel": panel, "icon": icon}

static func make_emblem(host, size: Vector2, edge: Color, fill: Color, accent: Color) -> Control:
	var root = Control.new()
	root.custom_minimum_size = size
	root.size = size
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var frame = PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiStyles.apply_panel_style(host, frame, Color(fill.r, fill.g, fill.b, 0.9), edge, int(min(size.x, size.y) * 0.11))
	root.add_child(frame)

	var gate = PanelContainer.new()
	gate.anchor_left = 0.24
	gate.anchor_top = 0.2
	gate.anchor_right = 0.76
	gate.anchor_bottom = 0.8
	UiStyles.apply_panel_style(host, gate, Color("112033"), accent, int(min(size.x, size.y) * 0.08))
	root.add_child(gate)

	var slit_top = ColorRect.new()
	slit_top.color = host.TEXT_MAIN
	slit_top.anchor_left = 0.2
	slit_top.anchor_top = 0.36
	slit_top.anchor_right = 0.68
	slit_top.anchor_bottom = 0.4
	gate.add_child(slit_top)

	var slit_bottom = ColorRect.new()
	slit_bottom.color = host.TEXT_MAIN
	slit_bottom.anchor_left = 0.2
	slit_bottom.anchor_top = 0.52
	slit_bottom.anchor_right = 0.68
	slit_bottom.anchor_bottom = 0.56
	gate.add_child(slit_bottom)

	var lock_ring = PanelContainer.new()
	lock_ring.anchor_left = 0.63
	lock_ring.anchor_top = 0.34
	lock_ring.anchor_right = 0.94
	lock_ring.anchor_bottom = 0.66
	UiStyles.apply_panel_style(host, lock_ring, Color("0d1624"), accent, int(min(size.x, size.y) * 0.2))
	gate.add_child(lock_ring)

	var keyhole = PanelContainer.new()
	keyhole.anchor_left = 0.35
	keyhole.anchor_top = 0.35
	keyhole.anchor_right = 0.65
	keyhole.anchor_bottom = 0.65
	UiStyles.apply_panel_style(host, keyhole, accent, accent, int(min(size.x, size.y) * 0.2))
	lock_ring.add_child(keyhole)

	var echo_a = ColorRect.new()
	echo_a.color = edge
	echo_a.anchor_left = 0.14
	echo_a.anchor_top = 0.72
	echo_a.anchor_right = 0.44
	echo_a.anchor_bottom = 0.74
	echo_a.rotation = deg_to_rad(-40.0)
	root.add_child(echo_a)

	var echo_b = ColorRect.new()
	echo_b.color = edge
	echo_b.anchor_left = 0.18
	echo_b.anchor_top = 0.8
	echo_b.anchor_right = 0.48
	echo_b.anchor_bottom = 0.81
	echo_b.rotation = deg_to_rad(-40.0)
	root.add_child(echo_b)

	return root
