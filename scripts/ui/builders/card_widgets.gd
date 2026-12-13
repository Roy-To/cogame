extends RefCounted

static func attach_action_icon_label_visual(host, button: Button) -> Dictionary:
	var margin = MarginContainer.new()
	margin.visible = false
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 8)
	button.add_child(margin)

	var row = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	margin.add_child(row)

	var image = TextureRect.new()
	image.custom_minimum_size = Vector2(64, 64)
	image.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(image)

	var copy = VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	copy.add_theme_constant_override("separation", 2)
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(copy)

	var title = Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", host.TEXT_MAIN)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_child(title)

	var detail = Label.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 18)
	detail.add_theme_color_override("font_color", host.TEXT_MUTE)
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_child(detail)

	var badge = Label.new()
	badge.custom_minimum_size = Vector2(104, 0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 15)
	badge.add_theme_color_override("font_color", host.GOLD)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(badge)
	return {"root": margin, "image": image, "title": title, "detail": detail, "badge": badge}

static func attach_card_visual(button: Button, compact: bool) -> Dictionary:
	var aspect = AspectRatioContainer.new()
	aspect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aspect.ratio = 0.75
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	aspect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(aspect)

	var root = Control.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.clip_contents = true
	root.visible = false
	aspect.add_child(root)

	var pixel_frame = Panel.new()
	pixel_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pixel_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixel_frame.visible = false
	root.add_child(pixel_frame)

	var pixel_header = ColorRect.new()
	set_card_visual_rect(pixel_header, 0.025, 0.025, 0.975, 0.17)
	pixel_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixel_header.visible = false
	root.add_child(pixel_header)

	var pixel_art_border = Panel.new()
	set_card_visual_rect(pixel_art_border, 0.06, 0.18, 0.94, 0.62)
	pixel_art_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixel_art_border.visible = false
	root.add_child(pixel_art_border)

	var art = TextureRect.new()
	art.anchor_left = 0.09
	art.anchor_top = 0.15
	art.anchor_right = 0.91
	art.anchor_bottom = 0.61
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(art)

	var pixel_type_bar = ColorRect.new()
	set_card_visual_rect(pixel_type_bar, 0.06, 0.59, 0.94, 0.70)
	pixel_type_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixel_type_bar.visible = false
	root.add_child(pixel_type_bar)

	var frame = TextureRect.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)

	var cost = make_card_visual_label(root, 15 if compact else 18, HORIZONTAL_ALIGNMENT_CENTER)
	set_card_visual_rect(cost, 0.015, 0.015, 0.235, 0.17)
	var name = make_card_visual_label(root, 13 if compact else 17, HORIZONTAL_ALIGNMENT_CENTER)
	set_card_visual_rect(name, 0.22, 0.035, 0.95, 0.16)
	var type_label = make_card_visual_label(root, 10 if compact else 12, HORIZONTAL_ALIGNMENT_CENTER)
	set_card_visual_rect(type_label, 0.19, 0.62, 0.81, 0.71)
	var shop_price = make_card_visual_label(root, 14 if compact else 16, HORIZONTAL_ALIGNMENT_CENTER)
	set_card_visual_rect(shop_price, 0.60, 0.18, 0.94, 0.30)
	shop_price.visible = false
	shop_price.add_theme_color_override("font_color", Color("f4d06f"))
	var shop_price_style = StyleBoxFlat.new()
	shop_price_style.bg_color = Color("08131c", 0.94)
	shop_price_style.border_color = Color("f4d06f")
	shop_price_style.set_border_width_all(2)
	shop_price_style.set_corner_radius_all(3)
	shop_price.add_theme_stylebox_override("normal", shop_price_style)
	var effect = RichTextLabel.new()
	effect.bbcode_enabled = false
	effect.fit_content = false
	effect.scroll_active = false
	effect.scroll_following = false
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect.add_theme_font_size_override("normal_font_size", 11 if compact else 13)
	effect.add_theme_color_override("default_color", Color("f7efe3"))
	effect.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.03, 0.95))
	effect.add_theme_constant_override("shadow_offset_x", 1)
	effect.add_theme_constant_override("shadow_offset_y", 1)
	root.add_child(effect)
	set_card_visual_rect(effect, 0.105, 0.72, 0.895, 0.96)

	var pixel_selection = Panel.new()
	pixel_selection.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pixel_selection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixel_selection.visible = false
	var selection_style = StyleBoxFlat.new()
	selection_style.bg_color = Color(0, 0, 0, 0)
	selection_style.border_color = Color("f4d06f")
	selection_style.set_border_width_all(4)
	selection_style.set_corner_radius_all(0)
	pixel_selection.add_theme_stylebox_override("panel", selection_style)
	root.add_child(pixel_selection)

	return {
		"aspect": aspect,
		"root": root,
		"art": art,
		"frame": frame,
		"cost": cost,
		"name": name,
		"type": type_label,
		"shop_price": shop_price,
		"effect": effect,
		"pixel_frame": pixel_frame,
		"pixel_header": pixel_header,
		"pixel_art_border": pixel_art_border,
		"pixel_type_bar": pixel_type_bar,
		"pixel_selection": pixel_selection
	}

static func attach_preview_visual(button: Button) -> Dictionary:
	var visual = attach_card_visual(button, true)
	# The non-interactive side of an upgrade must not require scrolling.
	# Allow longer effects to use the lower part of the artwork.
	var panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	set_card_visual_rect(panel, 0.06, 0.61, 0.94, 0.94)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("0e192af5")
	style.set_corner_radius_all(5)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	visual.root.add_child(panel)
	var copy = VBoxContainer.new()
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(copy)
	visual.type.reparent(copy, false)
	visual.type.add_theme_color_override("font_color", Color("ffcf76"))
	visual.effect.reparent(copy, false)
	visual.effect.fit_content = true
	visual.effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	visual.preview_cost = make_card_visual_label(copy, 16, HORIZONTAL_ALIGNMENT_CENTER)
	visual.preview_cost.add_theme_color_override("font_color", Color("efbef8"))
	visual.preview_cost.hide()
	return visual

static func make_card_visual_label(parent: Control, font_size: int, alignment: HorizontalAlignment) -> Label:
	var label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("f7efe3"))
	label.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.03, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(label)
	return label

static func set_card_visual_rect(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = 0
	control.offset_top = 0
	control.offset_right = 0
	control.offset_bottom = 0
